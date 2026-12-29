/*
 * Anbernic RG35XXSP, as far as the software of its first card needs it
 *
 * Nobody who writes that software has the handheld at hand. This machine is
 * put together from the drivers of Linux, U-Boot and Trusted Firmware: it
 * shows that these parts fit together, not that the real chip is happy.
 *
 * -M rg35xxsp[,chips=lpddr3|lpddr4][,speed=0x5c00][,wrong=hang][,sound=FILE]
 * (speed: what the fuses say of the processor; 0x6c00 is a fast one, 0x5c00 a slow one)
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#include "qemu/osdep.h"
#include "qemu/bcd.h"
#include "qemu/units.h"
#include "qemu/error-report.h"
#include "qemu/log.h"
#include "qemu/timer.h"
#include "qapi/error.h"
#include "hw/arm/machines-qom.h"
#include "hw/arm/bsa.h"
#include "hw/boards.h"
#include "hw/char/serial-mm.h"
#include "hw/i2c/allwinner-i2c.h"
#include "hw/i2c/i2c.h"
#include "hw/intc/arm_gic.h"
#include "hw/irq.h"
#include "hw/qdev-properties.h"
#include "hw/sd/allwinner-sdhost.h"
#include "hw/sd/sd.h"
#include "hw/timer/allwinner-a10-pit.h"
#include "hw/usb.h"
#include "hw/usb/hcd-ehci.h"
#include "hw/usb/hcd-ohci.h"
#include "hw/watchdog/allwinner-wdt.h"
#include "system/address-spaces.h"
#include "system/block-backend.h"
#include "system/blockdev.h"
#include "system/reset.h"
#include "system/rtc.h"
#include "system/runstate.h"
#include "system/system.h"
#include "target/arm/arm-powerctl.h"
#include "target/arm/cpu.h"
#include "target/arm/cpu-qom.h"
#include "ui/console.h"
#include "ui/input.h"

#define DEV_BASE 0x01000000u
#define DEV_SIZE 0x09000000u
#define DRAM 0x40000000u
#define SPIS 192

#define CCU 0x03001000u
#define PIO 0x0300B000u
#define SYSCON 0x03000000u
#define DRAM_COM 0x047FA000u
#define DRAM_CTL 0x047FB000u
#define DRAM_PHY 0x04800000u
#define TCON_LCD 0x06511000u
#define RTC 0x07000000u
#define CPUCFG 0x09010000u
#define PLANES 0x01100000u
#define DE_TOP 0x01008000u
#define DE_END 0x01400000u
#define DMA 0x03002000u
#define CODEC 0x05096000u
#define PWM 0x0300A000u
#define USB_PHY 0x05100400u
#define USB_EHCI 0x05101000u
#define USB_OHCI 0x05101400u
#define USB_PMU 0x05101800u

typedef struct {
    MachineState parent;
    ARMCPU *cpu[4];
    GICState gic;
    AwSdHostState mmc[3];
    AWI2CState r_i2c;
    AwWdtState wdt;
    AwA10PITState pit;
    EHCISysBusState ehci;
    OHCISysBusState ohci;
    bool usb_power;
    MemoryRegion sram, dev, fold_col, fold_row;
    uint8_t *reg;                       /* every register, as written */
    BlockBackend *card;
    qemu_irq spi[SPIS];
    I2CSlave *pmic;
    QemuConsole *con;
    QEMUTimer *vsync, *play;
    int64_t played;                     /* bytes of sound since the start */
    int64_t play_begin;
    FILE *sound;
    char *sound_file;
    uint32_t level[9];                  /* what the outside does to the pins */
    uint32_t panel_was, panel_word;     /* its pins as last seen, the bits that came so far */
    int panel_bits;
    bool panel_awake, panel_shows, panel_deaf;
    char *memory, *wrong, *speed;
    bool adapter;                       /* plugged in from the start */
} Sp;

#define TYPE_SP MACHINE_TYPE_NAME("rg35xxsp")
DECLARE_INSTANCE_CHECKER(Sp, SP, TYPE_SP)

static inline uint32_t rd(Sp *s, uint32_t a) { return ldl_le_p(s->reg + (a - DEV_BASE)); }
static inline void wr(Sp *s, uint32_t a, uint32_t v) { stl_le_p(s->reg + (a - DEV_BASE), v); }
/* The light behind the screen: its channel runs, and is up for a part of the time. */
static inline bool lit(Sp *s) { return (rd(s, PWM + 0x40) & 1) && (rd(s, PWM + 0x64) & 0xffff); }

/* === The power chip ======================================================= */

typedef struct { I2CSlave i2c; uint8_t regs[256], ptr, count; } Pmic;
#define TYPE_PMIC "axp717_pmu"
DECLARE_INSTANCE_CHECKER(Pmic, PMIC, TYPE_PMIC)

/* Its line to the processor, through the controller at NMI (GIC input 103). */
#define NMI 0x07010320u
static void pmic_irq(void)
{
    Sp *s = SP(qdev_get_machine());
    uint8_t *r = PMIC(s->pmic)->regs, on = 0;
    for (int i = 0; i < 5; i++) on |= r[0x40 + i] & r[0x48 + i];
    qemu_set_irq(s->spi[103], on && (rd(s, NMI + 4) & 1));
}

static void memory_volts(void);
static bool dram_kind(Sp *s);

static int pmic_event(I2CSlave *i, enum i2c_event e) { PMIC(i)->count = 0; return 0; }
/* The current from the battery is made up, so that a test sees which parts are off: 90
 * for all that is always on, 120 for the light, 80 for the picture, 80 for a processor
 * that runs faster than 1 GHz. */
static uint8_t pmic_recv(I2CSlave *i)
{
    Sp *s = SP(qdev_get_machine());
    Pmic *p = PMIC(i);
    if (p->ptr == 0xca) {
        int most = 90 + lit(s) * 120 + (rd(s, TCON_LCD) >> 31) * 80 + ((rd(s, CCU) >> 8 & 0xff) >= 42) * 80;
        p->regs[0xca] = most >> 8;
        p->regs[0xcb] = most;
    }
    return p->regs[p->ptr++];
}
static int pmic_send(I2CSlave *i, uint8_t v)
{
    Pmic *p = PMIC(i);
    if (p->count++ == 0) { p->ptr = v; return 0; }
    qemu_log_mask(LOG_UNIMP, "axp717: %02x = %02x\n", p->ptr, v);
    if (p->ptr == 0x27 && (v & 1)) qemu_system_shutdown_request(SHUTDOWN_CAUSE_GUEST_SHUTDOWN);
    if (p->ptr >= 0x48 && p->ptr <= 0x4c) p->regs[p->ptr++] &= ~v;  /* interrupts seen */
    else p->regs[p->ptr++] = v;
    if (p->ptr > 0x40 && p->ptr <= 0x4d) pmic_irq();
    if (p->ptr == 0x86) memory_volts();
    return 0;
}
static void pmic_init(Object *o)
{
    Pmic *p = PMIC(o);
    p->regs[0x00] = 0x08;       /* there is a battery */
    p->regs[0x20] = 0x01;       /* switched on by its key */
    p->regs[0xa4] = 77;         /* percent */
    p->regs[0xc4] = 3900 >> 8;  /* millivolts */
    p->regs[0xc5] = 3900 & 0xff;
}
static void pmic_class(ObjectClass *c, const void *d)
{
    I2CSlaveClass *k = I2C_SLAVE_CLASS(c);
    k->event = pmic_event; k->recv = pmic_recv; k->send = pmic_send;
}

/* === The clock chip (PCF8563): the time of -rtc, and it takes another ======= */

typedef struct { I2CSlave i2c; uint8_t regs[16], ptr, count; time_t offset; } ClockChip;
#define TYPE_CLOCK "rg35xxsp_pcf8563"
DECLARE_INSTANCE_CHECKER(ClockChip, CLOCKCHIP, TYPE_CLOCK)

static int clock_event(I2CSlave *i, enum i2c_event e)
{
    ClockChip *c = CLOCKCHIP(i);
    c->count = 0;
    if (e == I2C_START_RECV) {
        struct tm t;
        qemu_get_timedate(&t, c->offset);
        c->regs[2] = to_bcd(t.tm_sec); c->regs[3] = to_bcd(t.tm_min); c->regs[4] = to_bcd(t.tm_hour);
        c->regs[5] = to_bcd(t.tm_mday); c->regs[6] = t.tm_wday; c->regs[7] = to_bcd(t.tm_mon + 1); c->regs[8] = to_bcd(t.tm_year % 100);
    }
    return 0;
}
static uint8_t clock_recv(I2CSlave *i) { ClockChip *c = CLOCKCHIP(i); return c->regs[c->ptr++ & 15]; }
static int clock_send(I2CSlave *i, uint8_t v)
{
    ClockChip *c = CLOCKCHIP(i);
    if (c->count++ == 0) { c->ptr = v; return 0; }
    c->regs[c->ptr & 15] = v;
    if ((c->ptr++ & 15) == 8) {
        struct tm t = { .tm_sec = from_bcd(c->regs[2] & 0x7f), .tm_min = from_bcd(c->regs[3] & 0x7f), .tm_hour = from_bcd(c->regs[4] & 0x3f),
            .tm_mday = from_bcd(c->regs[5] & 0x3f), .tm_mon = from_bcd(c->regs[7] & 0x1f) - 1, .tm_year = 100 + from_bcd(v) };
        c->offset = qemu_timedate_diff(&t);
    }
    return 0;
}
static void clock_class(ObjectClass *o, const void *d)
{
    I2CSlaveClass *k = I2C_SLAVE_CLASS(o);
    k->event = clock_event; k->recv = clock_recv; k->send = clock_send;
}

/* === Memory: right only with the right kind, voltage and shape ============ */

static bool dram_right(Sp *s)
{
    uint32_t m = rd(s, DRAM_CTL);
    bool four = !s->memory || strcmp(s->memory, "lpddr3") != 0;
    int volt = PMIC(s->pmic)->regs[0x85] & 0x7f;
    return (m & 0x3f) == (four ? 0x20 : 0x08) && volt == (four ? 60 : 70)
        && ((m >> 24) & 3) == 1 && !(m & (1 << 12));
}

/* The voltage changes while the memory is in use. */
static void memory_volts(void)
{
    Sp *s = SP(qdev_get_machine());
    if (dram_kind(s)) qemu_log_mask(LOG_GUEST_ERROR, "memory voltage now %s\n", dram_right(s) ? "right" : "WRONG");
}

static bool dram_kind(Sp *s)
{
    return (rd(s, DRAM_CTL) & 0x3f) == (!s->memory || strcmp(s->memory, "lpddr3") != 0 ? 0x20 : 0x08);
}

static uint32_t dram_read(Sp *s, uint32_t a, uint32_t v)
{
    if (a >= DRAM_PHY) {
        uint32_t o = a - DRAM_PHY;
        bool ok = dram_right(s);
        switch (o) {
        case 0x180: return 4;
        case 0x184: return ok ? 0x0f : dram_kind(s) || !s->wrong ? 0x20 : 0;
        case 0x188: return 0x0f;
        case 0x258: case 0x25c: case 0x318: case 0x31c: return ok ? 0x10 : 0;
        case 0x840: case 0xa40: return ok ? 0x0c : 0x0f;
        case 0x8e0: case 0xae0: return ok ? 0x03 : 0x0f;
        }
        o &= ~0x200u;
        if (o >= 0x850 && o < 0x960) return (o >= 0x898 && o < 0x8e0) || o >= 0x938 ? 0x40 : 0x10;
        return v;
    }
    switch (a - DRAM_CTL) {
    case 0x004: case 0x1bc: case 0x324: return 1;
    case 0x010: return v & 0x7fffffff;
    }
    return v;
}

/* 1 GiB: 10 address lines for the column, 15 for the row. With more than
 * that set, the memory is seen folded, and that is how its size is found. */
static void dram_fold(Sp *s)
{
    uint32_t cols = rd(s, DRAM_CTL + 0x210), rows = rd(s, DRAM_CTL + 0x21c);
    memory_region_set_enabled(&s->fold_col, cols == 0x1F00);
    memory_region_set_enabled(&s->fold_row, (rows & 0xff) != 0x0f && (rows >> 8) == 0x0f);
}

/* === Pins ================================================================= */

static const int bank_irq[9] = { 51, -1, 52, 53, 43, 54, 55, 56, 57 };

static uint32_t pin_mode(Sp *s, int b, int p)
{
    return (rd(s, PIO + b * 0x24 + p / 8 * 4) >> (p % 8 * 4)) & 0xf;
}

static uint32_t pin_data(Sp *s, int b)
{
    uint32_t out = rd(s, PIO + b * 0x24 + 0x10), v = 0;
    for (int p = 0; p < 32; p++) {
        uint32_t m = pin_mode(s, b, p);
        uint32_t bit = m == 1 ? out >> p & 1 : (m == 0 || m == 6 || m == 14) ? s->level[b] >> p & 1 : 0;
        v |= bit << p;
    }
    return v;
}

static void pin_irq(Sp *s, int b)
{
    uint32_t at = PIO + 0x200 + b * 0x20;
    if (bank_irq[b] >= 0) qemu_set_irq(s->spi[bank_irq[b]], (rd(s, at + 0x10) & rd(s, at + 0x14)) != 0);
}

static void pin_set(Sp *s, int b, int p, int v)
{
    int was = s->level[b] >> p & 1;
    if (was == v) return;
    s->level[b] = deposit32(s->level[b], p, 1, v);
    uint32_t at = PIO + 0x200 + b * 0x20;
    int how = rd(s, at + p / 8 * 4) >> (p % 8 * 4) & 0xf;
    if (how == 4 || (how == 0 && v) || (how == 1 && !v) || (how == 2 && v) || (how == 3 && !v))
        wr(s, at + 0x14, rd(s, at + 0x14) | 1u << p);
    pin_irq(s, b);
}

/* === The panel ============================================================
 *
 * Port I: 8 select, 9 clock, 10 data, 14 reset (0: it is held), 15 its power. It takes
 * words of nine bits, the first one says whether the other eight are data. Without power
 * or in reset it forgets all; it shows a picture when it has been told how to work
 * (some data), to wake up (0x11) and to show (0x29). */

static void panel_pins(Sp *s)
{
    uint32_t now = 0;
    for (int p = 8; p < 16; p++) if (pin_mode(s, 8, p) == 1) now |= rd(s, PIO + 8 * 0x24 + 0x10) & 1u << p;
    uint32_t was = s->panel_was, up = now & ~was;
    s->panel_was = now;
    if ((now >> 14 & 3) != 3) {
        if ((was >> 14 & 3) != (now >> 14 & 3)) qemu_log_mask(LOG_GUEST_ERROR, "panel: %s\n", now >> 15 & 1 ? "in reset" : "without power");
        s->panel_awake = s->panel_shows = false;
        s->panel_deaf = true;
        return;
    }
    if (now >> 8 & 1) { s->panel_bits = s->panel_word = 0; return; }
    if (!(up >> 9 & 1) || ++s->panel_bits > 9) return;
    s->panel_word = s->panel_word << 1 | (now >> 10 & 1);
    if (s->panel_bits < 9) return;
    if (s->panel_word >> 8) { s->panel_deaf = false; return; }
    switch (s->panel_word) {
    case 0x10: s->panel_awake = false; break;
    case 0x11: s->panel_awake = !s->panel_deaf; break;
    case 0x28: s->panel_shows = false; break;
    case 0x29: s->panel_shows = true; break;
    default: return;
    }
    qemu_log_mask(LOG_GUEST_ERROR, "panel: told 0x%02x, %s and %s\n", s->panel_word, s->panel_awake ? "awake" : "asleep",
                  s->panel_shows ? "shows" : "shows nothing");
}

/* === The USB socket =======================================================
 *
 * `qom-set /machine adapter true` plugs in an adapter with what -device has put on the bus
 * usb-bus.0. The controllers can be reached when their clocks run and their resets have
 * ended. They see the devices when the socket gives power and belongs to them, and the part
 * that carries the bits is awake. */

static void usb_reach(Sp *s)
{
    uint32_t gate = rd(s, CCU + 0xa8c), clock = rd(s, CCU + 0xa70);
    memory_region_set_enabled(sysbus_mmio_get_region(SYS_BUS_DEVICE(&s->ehci), 0), gate >> 4 & gate >> 20 & 1);
    memory_region_set_enabled(sysbus_mmio_get_region(SYS_BUS_DEVICE(&s->ohci), 0), gate & gate >> 16 & clock >> 31 & 1);
}

static void usb_look(Sp *s)
{
    bool adapter = s->level[8] >> 4 & 1;
    bool gives = pin_mode(s, 8, 16) == 1 && (rd(s, PIO + 8 * 0x24 + 0x10) >> 16 & 1) && (PMIC(s->pmic)->regs[0x19] >> 4 & 1);
    bool awake = (rd(s, CCU + 0xa70) >> 29 & 3) == 3 && (rd(s, CCU + 0xa78) >> 29 & 3) == 3
        && !(rd(s, USB_PHY + 0x10) & 8) && !(rd(s, USB_PMU + 0x10) & 8) && !(rd(s, 0x05310810) & 8);
    bool ours = !(rd(s, USB_PHY + 0x20) & 1) && (rd(s, USB_PMU) & 0x701) == 0x701 && (rd(s, USB_PHY) >> 14 & 3) == 2;
    bool now = adapter && gives && awake && ours;
    if (now != s->usb_power)
        qemu_log_mask(LOG_GUEST_ERROR, "usb: devices %s (adapter %d, power %d, awake %d, routed %d)\n",
                      now ? "work" : "are off", adapter, gives, awake, ours);
    s->usb_power = now;
    USBBus *bus = USB_BUS(qdev_get_child_bus(DEVICE(&s->ehci), "usb-bus.0"));
    USBPort *p;
    QTAILQ_FOREACH(p, &bus->used, next) {
        if (!p->dev || p->dev->attached == now) continue;
        if (now) usb_device_attach(p->dev, &error_abort); else usb_device_detach(p->dev);
    }
}

static bool get_adapter(Object *o, Error **e) { return SP(o)->adapter; }
static void set_adapter(Object *o, bool v, Error **e)
{
    Sp *s = SP(o);
    s->adapter = v;
    if (s->spi[57]) pin_set(s, 8, 4, v); else s->level[8] = deposit32(s->level[8], 4, 1, v);
}

/* === Screen =============================================================== */

/* The display engine can be reached when its clocks run, its reset has ended
 * and SRAM C belongs to it and not to the processor. Until then what is
 * written to it is lost, and it has no picture for the screen. */
static bool de_open(Sp *s)
{
    uint32_t gate = rd(s, CCU + 0x60c);
    return rd(s, CCU + 0x600) >> 31 && (gate & 1) && (gate >> 16 & 1) && !(rd(s, SYSCON + 4) >> 24 & 1);
}

static void vsync(void *o)
{
    Sp *s = o;
    int64_t now = qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL);
    if (rd(s, TCON_LCD) >> 31) {
        uint32_t i = rd(s, TCON_LCD + 4) | 1u << 15;
        wr(s, TCON_LCD + 4, i);
        qemu_set_irq(s->spi[64], i >> 31 && i >> 15 & 1);
    }
    /* `eject -f sd0` in the monitor pulls the card out, `change sd0 FILE raw` puts it in. */
    pin_set(s, 5, 6, !s->card || !blk_is_inserted(s->card));
    usb_look(s);
    timer_mod(s->vsync, now + NANOSECONDS_PER_SECOND / 60);
}

static void sp_draw(void *o)
{
    Sp *s = o;
    DisplaySurface *d = qemu_console_surface(s->con);
    if (surface_width(d) != 640 || surface_height(d) != 480) {
        qemu_console_resize(s->con, 640, 480);
        d = qemu_console_surface(s->con);
    }
    memset(surface_data(d), 0, surface_stride(d) * 480);
    if (!s->panel_awake || !s->panel_shows || !lit(s)) {
        /* It sleeps, or has no light behind it. */
    } else if (rd(s, TCON_LCD) >> 31 && !(de_open(s) && rd(s, DE_TOP + 0x100) & 1)) {
        uint32_t *px = surface_data(d);         /* the timing runs, nobody has a picture: blue */
        for (int i = 0; i < 480 * (int)surface_stride(d) / 4; i++) px[i] = 0x0000ff;
    } else if (rd(s, TCON_LCD) >> 31)
        for (int ch = 0; ch < 12; ch++) {
            uint32_t at = PLANES + ch * 0x20000 + 0x1000;
            uint32_t attr = rd(s, at), size = rd(s, at + 4), pos = rd(s, at + 8), pitch = rd(s, at + 0xc);
            uint32_t mem = rd(s, at + (ch < 6 ? 0x18 : 0x10));
            if (!(attr & 1) || !mem) continue;
            int w = (size & 0x1fff) + 1, h = (size >> 16 & 0x1fff) + 1, x = pos & 0xffff, y = pos >> 16;
            if (w > 640 - x) w = 640 - x;
            for (int r = 0; r < h && y + r < 480 && w > 0; r++)
                address_space_read(&address_space_memory, mem + (hwaddr)r * pitch, MEMTXATTRS_UNSPECIFIED,
                                   (uint8_t *)surface_data(d) + (y + r) * surface_stride(d) + x * 4, w * 4);
        }
    dpy_gfx_update_full(s->con);
}
static void sp_invalidate(void *o) { }
static const GraphicHwOps sp_gfx = { .invalidate = sp_invalidate, .gfx_update = sp_draw };

/* === Sound ================================================================
 *
 * The one use of the DMA engine that matters here: samples from memory into
 * the codec, 44100 a second with 2 channels of 16 bits, in a ring that the
 * driver describes. They go to a file (-M rg35xxsp,sound=FILE). */

static void dma_irq(Sp *s)
{
    qemu_set_irq(s->spi[42], (rd(s, DMA) & rd(s, DMA + 0x10)) || (rd(s, DMA + 4) & rd(s, DMA + 0x14)));
}

static void dma_load(Sp *s, uint32_t ch, uint32_t lli)
{
    uint32_t w[6];
    address_space_read(&address_space_memory, (lli & ~3u) | (uint64_t)(lli & 3) << 32, MEMTXATTRS_UNSPECIFIED, w, sizeof w);
    qemu_log_mask(LOG_UNIMP, "dma: %08x %08x %08x %08x %08x %08x\n", le32_to_cpu(w[0]), le32_to_cpu(w[1]),
                  le32_to_cpu(w[2]), le32_to_cpu(w[3]), le32_to_cpu(w[4]), le32_to_cpu(w[5]));
    wr(s, ch + 0x0c, le32_to_cpu(w[0]));
    wr(s, ch + 0x10, le32_to_cpu(w[1]));
    wr(s, ch + 0x14, le32_to_cpu(w[2]));
    wr(s, ch + 0x18, le32_to_cpu(w[3]));
    wr(s, ch + 0x1c, le32_to_cpu(w[4]));
    wr(s, ch + 0x08, le32_to_cpu(w[5]));        /* the one after it: the driver counts from there */
}

static void dma_start(Sp *s, int n)
{
    dma_load(s, DMA + 0x100 + n * 0x40, rd(s, DMA + 0x100 + n * 0x40 + 8));
    s->played = 0;
    s->play_begin = qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL);
}

static void play(void *o)
{
    Sp *s = o;
    int64_t now = qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL);
    for (int n = 0; n < 16; n++) {
        uint32_t ch = DMA + 0x100 + n * 0x40;
        if (!(rd(s, ch) & 1) || (rd(s, ch + 4) & 2) || rd(s, ch + 0x14) != CODEC + 0x20) continue;
        int64_t due = muldiv64(now - s->play_begin, 44100 * 4, NANOSECONDS_PER_SECOND) & ~3ll;
        while (s->played < due) {
            uint32_t left = rd(s, ch + 0x18), k = MIN(left, MIN(due - s->played, 512));
            uint8_t b[512];
            if (k == 0) break;
            address_space_read(&address_space_memory, rd(s, ch + 0x10), MEMTXATTRS_UNSPECIFIED, b, k);
            if (s->sound) fwrite(b, 1, k, s->sound);
            wr(s, ch + 0x10, rd(s, ch + 0x10) + k);
            wr(s, ch + 0x18, left - k);
            s->played += k;
            if (left == k) {
                uint32_t next = rd(s, ch + 0x08), at = DMA + 0x10 + n / 8 * 4;
                wr(s, at, rd(s, at) | 2u << (n % 8 * 4));       /* one piece is done */
                if (next == 0xfffff800) { wr(s, ch, 0); wr(s, at, rd(s, at) | 4u << (n % 8 * 4)); break; }
                dma_load(s, ch, next);
            }
        }
        dma_irq(s);
    }
    timer_mod(s->play, now + SCALE_MS);
}

/* === All registers ======================================================== */

static uint64_t sp_read(void *o, hwaddr off, unsigned size)
{
    Sp *s = o;
    uint32_t a = DEV_BASE + (off & ~3u), v = rd(s, a);
    if (a >= CCU && a < CCU + 0x100 && v >> 31) v |= 1u << 28;          /* a PLL is steady */
    else if (a >= DRAM_COM && a < DRAM_PHY + 0x1000) v = dram_read(s, a, v);
    else if (a >= PIO && a < PIO + 9 * 0x24 && (a - PIO) % 0x24 == 0x10) v = pin_data(s, (a - PIO) / 0x24);
    else if (a == 0x06000000u) v = 0xc1a01221;          /* an HDMI sender by DesignWare */
    else if (a == 0x06000004u) v = 0x00f30000;
    else if (a == SYSCON + 0x24) v = 0x18230000 | (v & 0x8000);
    else if (a < DE_END && !de_open(s)) v = 0;
    qemu_log_mask(LOG_UNIMP, "R %08x = %08x\n", a, v);
    v >>= (off & 3) * 8;
    return size == 4 ? v : v & ((1u << size * 8) - 1);
}

static void sp_write(void *o, hwaddr off, uint64_t val, unsigned size)
{
    Sp *s = o;
    uint32_t a = DEV_BASE + (off & ~3u), old = rd(s, a);
    uint32_t v = size == 4 ? val : deposit32(old, (off & 3) * 8, size * 8, val);
    qemu_log_mask(LOG_UNIMP, "W %08x = %08x\n", a, v);
    if (a < DE_END && !de_open(s)) {
        qemu_log_mask(LOG_GUEST_ERROR, "display engine: closed, %08x is lost\n", a);
        return;
    }
    if (a == DRAM_CTL) qemu_log_mask(LOG_GUEST_ERROR, "memory set to %08x: %s\n", v, dram_right(s) ? "right" : "wrong");
    if (a >= PIO + 0x200 && a < PIO + 0x320 && (a & 0x1f) == 0x14) {
        wr(s, a, old & ~v);
        pin_irq(s, (a - PIO - 0x200) / 0x20);
        return;
    }
    if (a == DMA + 0x10 || a == DMA + 0x14) { wr(s, a, old & ~v); dma_irq(s); return; }
    wr(s, a, v);
    if (a >= PIO + 8 * 0x24 && a <= PIO + 8 * 0x24 + 0x10) panel_pins(s);
    if (a >= DMA + 0x100 && a < DMA + 0x500 && (a & 0x3f) == 0 && (v & ~old & 1)) dma_start(s, (a - DMA - 0x100) / 0x40);
    if (a == DMA || a == DMA + 4) dma_irq(s);
    if (a == NMI + 4) pmic_irq();
    if (a >= PIO + 0x200 && a < PIO + 0x320 && (a & 0x1f) == 0x10) pin_irq(s, (a - PIO - 0x200) / 0x20);
    if (a == TCON_LCD + 4) qemu_set_irq(s->spi[64], v >> 31 && v >> 15 & 1);
    if (a >= DRAM_CTL + 0x200 && a < DRAM_CTL + 0x220) dram_fold(s);
    if (a == CCU + 0xa8c || a == CCU + 0xa70) usb_reach(s);
    if (a == CPUCFG)
        for (int i = 1; i < 4; i++)
            if ((v & ~old) >> i & 1)
                arm_set_cpu_on(i, rd(s, CPUCFG + 0x40 + i * 8), 0, 3, true);
}

static const MemoryRegionOps sp_ops = {
    .read = sp_read, .write = sp_write, .endianness = DEVICE_LITTLE_ENDIAN,
    .valid = { .min_access_size = 1, .max_access_size = 4 },
};

/* === Buttons ============================================================== */

static void sp_key(DeviceState *dev, QemuConsole *src, InputEvent *e)
{
    Sp *s = SP(qdev_get_machine());
    static const struct { int key, bank, pin; } map[] = {
        { Q_KEY_CODE_Z, 0, 0 }, { Q_KEY_CODE_X, 0, 1 }, { Q_KEY_CODE_F4, 0, 2 }, { Q_KEY_CODE_F3, 0, 3 },
        { Q_KEY_CODE_RET, 0, 4 }, { Q_KEY_CODE_BACKSPACE, 0, 5 }, { Q_KEY_CODE_UP, 0, 6 },
        { Q_KEY_CODE_TAB, 0, 7 }, { Q_KEY_CODE_LEFT, 0, 8 }, { Q_KEY_CODE_RIGHT, 0, 9 },
        { Q_KEY_CODE_Q, 0, 10 }, { Q_KEY_CODE_P, 0, 11 }, { Q_KEY_CODE_E, 0, 12 }, { Q_KEY_CODE_DOWN, 4, 0 },
        { Q_KEY_CODE_EQUAL, 4, 1 }, { Q_KEY_CODE_MINUS, 4, 2 }, { Q_KEY_CODE_F1, 4, 3 }, { Q_KEY_CODE_L, 4, 7 },
    };
    InputKeyEvent *k = e->u.key.data;
    int q = qemu_input_key_value_to_qcode(k->key);
    /* 54 degrees, and 100 while H is held down. */
    if (q == Q_KEY_CODE_H) for (int i = 0; i < 4; i++) wr(s, 0x050704c0 + 4 * i, k->down ? 2107 : 2675);
    /* Each J takes 4 % out of the battery. */
    if (q == Q_KEY_CODE_J && k->down) PMIC(s->pmic)->regs[0xa4] -= MIN(4, PMIC(s->pmic)->regs[0xa4]);
    /* The power key is at the power chip, which notes both ends of a press. */
    if (q == Q_KEY_CODE_F12) { PMIC(s->pmic)->regs[0x49] |= k->down ? 0x02 : 0x01; pmic_irq(); }
    for (int i = 0; i < ARRAY_SIZE(map); i++)
        if (map[i].key == q) pin_set(s, map[i].bank, map[i].pin, !k->down);
}
static const QemuInputHandler sp_input = { .name = "RG35XXSP buttons", .mask = INPUT_EVENT_MASK_KEY, .event = sp_key };

/* === Start ================================================================ */

/* What the chip's own ROM does: 32 bytes of header, then as much as it says
 * from 8 KiB of the card into the SRAM. The first two instructions behind
 * the header are for both kinds of code; this begins with the 64-bit ones. */
static void sp_reset(void *o)
{
    Sp *s = o;
    static uint8_t head[512], keep[0x200];
    memcpy(keep, s->reg + (RTC - DEV_BASE), sizeof keep);
    memset(s->reg, 0, DEV_SIZE);
    memcpy(s->reg + (RTC - DEV_BASE), keep, sizeof keep);
    wr(s, USB_PHY + 0x10, 8); wr(s, USB_PMU + 0x10, 8); wr(s, 0x05310810, 8);       /* asleep */
    wr(s, USB_PHY + 0x20, 1);
    usb_reach(s);
    for (int b = 0; b < 9; b++)                 /* pins sleep until told otherwise */
        for (int i = 0; i < 4; i++) wr(s, PIO + b * 0x24 + i * 4, 0x77777777);
    for (int i = 0; i < 4; i++) wr(s, 0x050704c0 + 4 * i, 2675);     /* 54 degrees */
    wr(s, SYSCON + 4, 1u << 24);                /* SRAM C belongs to the processor */
    wr(s, 0x03006200, s->speed ? strtoul(s->speed, NULL, 0) : 0x6c00);
    PMIC(s->pmic)->ptr = 0;
    for (int i = 0; i < 4; i++) cpu_reset(CPU(s->cpu[i]));
    if (!s->card || blk_pread(s->card, 8 * KiB, 512, head, 0) < 0) { error_report("no card"); return; }
    uint32_t len = ldl_le_p(head + 16);
    if (memcmp(head + 4, "eGON.BT0", 8) != 0 || len > 0x30000) { error_report("nothing to start on the card"); return; }
    g_autofree uint8_t *spl = g_malloc(len);
    if (blk_pread(s->card, 8 * KiB, len, spl, 0) < 0) return;
    uint32_t sum = 0, want = ldl_le_p(spl + 12);
    stl_le_p(spl + 12, 0x5F0A6C39);
    for (uint32_t i = 0; i < len; i += 4) sum += ldl_le_p(spl + i);
    if (sum != want) { error_report("the start program is damaged"); return; }
    stl_le_p(spl + 12, want);
    memcpy(memory_region_get_ram_ptr(&s->sram), spl, len);
    memory_region_set_dirty(&s->sram, 0, len);
    cpu_set_pc(CPU(s->cpu[0]), 0x20060);
}

static void sp_init(MachineState *m)
{
    Sp *s = SP(m);
    MemoryRegion *sys = get_system_memory();
    s->reg = g_malloc0(DEV_SIZE);
    for (int i = 0; i < 9; i++) s->level[i] = ~0u;
    s->level[5] &= ~(1u << 6);                  /* a card is in the slot */
    s->level[8] &= ~(1u << 3);                  /* no headphones */
    set_adapter(OBJECT(m), s->adapter, NULL);

    for (int i = 0; i < 4; i++) {
        Object *c = object_new(ARM_CPU_TYPE_NAME("cortex-a53"));
        s->cpu[i] = ARM_CPU(c);
        object_property_set_bool(c, "has_el3", true, &error_fatal);
        object_property_set_bool(c, "has_el2", true, &error_fatal);
        object_property_set_int(c, "cntfrq", 24000000, &error_fatal);
        object_property_set_int(c, "mp-affinity", i, &error_fatal);
        object_property_set_bool(c, "start-powered-off", i > 0, &error_fatal);
        qdev_realize(DEVICE(c), NULL, &error_fatal);
    }

    memory_region_init_ram(&s->sram, NULL, "sram", 0x38000, &error_fatal);
    memory_region_add_subregion(sys, 0x20000, &s->sram);
    memory_region_add_subregion(sys, DRAM, m->ram);
    memory_region_init_alias(&s->fold_col, OBJECT(m), "fold-col", m->ram, 0, 4 * KiB);
    memory_region_add_subregion_overlap(sys, DRAM + 0x1000, &s->fold_col, 2);
    memory_region_init_alias(&s->fold_row, OBJECT(m), "fold-row", m->ram, 0, 4 * KiB);
    memory_region_add_subregion_overlap(sys, DRAM + 0x10000000, &s->fold_row, 2);
    memory_region_set_enabled(&s->fold_col, false);
    memory_region_set_enabled(&s->fold_row, false);
    memory_region_init_io(&s->dev, OBJECT(m), &sp_ops, s, "registers", DEV_SIZE);
    memory_region_add_subregion_overlap(sys, DEV_BASE, &s->dev, -10);

    object_initialize_child(OBJECT(m), "gic", &s->gic, TYPE_ARM_GIC);
    DeviceState *gic = DEVICE(&s->gic);
    qdev_prop_set_uint32(gic, "num-irq", SPIS + 32);
    qdev_prop_set_uint32(gic, "revision", 2);
    qdev_prop_set_uint32(gic, "num-cpu", 4);
    qdev_prop_set_bit(gic, "has-security-extensions", true);
    qdev_prop_set_bit(gic, "has-virtualization-extensions", true);
    sysbus_realize(SYS_BUS_DEVICE(gic), &error_fatal);
    static const hwaddr at[4] = { 0x03021000, 0x03022000, 0x03024000, 0x03026000 };
    for (int i = 0; i < 4; i++) sysbus_mmio_map(SYS_BUS_DEVICE(gic), i, at[i]);
    for (int i = 0; i < SPIS; i++) s->spi[i] = qdev_get_gpio_in(gic, i);
    for (int i = 0; i < 4; i++) {
        DeviceState *c = DEVICE(s->cpu[i]);
        int ppi = SPIS + i * 32;
        const int t[] = { [GTIMER_PHYS] = 30, [GTIMER_VIRT] = 27, [GTIMER_HYP] = 26, [GTIMER_SEC] = 29 };
        for (int k = 0; k < ARRAY_SIZE(t); k++) qdev_connect_gpio_out(c, k, qdev_get_gpio_in(gic, ppi + t[k]));
        sysbus_connect_irq(SYS_BUS_DEVICE(gic), i, qdev_get_gpio_in(c, ARM_CPU_IRQ));
        sysbus_connect_irq(SYS_BUS_DEVICE(gic), i + 4, qdev_get_gpio_in(c, ARM_CPU_FIQ));
        sysbus_connect_irq(SYS_BUS_DEVICE(gic), i + 8, qdev_get_gpio_in(c, ARM_CPU_VIRQ));
        sysbus_connect_irq(SYS_BUS_DEVICE(gic), i + 12, qdev_get_gpio_in(c, ARM_CPU_VFIQ));
        sysbus_connect_irq(SYS_BUS_DEVICE(gic), i + 16, qdev_get_gpio_in(gic, ppi + 25));
    }

    serial_mm_init(sys, 0x05000000, 2, s->spi[0], 115200, serial_hd(0), DEVICE_LITTLE_ENDIAN);

    for (int i = 0; i < 3; i++) {
        g_autofree char *name = g_strdup_printf("mmc%d", i);
        object_initialize_child(OBJECT(m), name, &s->mmc[i], TYPE_AW_SDHOST_SUN50I_A64);
        object_property_set_link(OBJECT(&s->mmc[i]), "dma-memory", OBJECT(sys), &error_fatal);
        sysbus_realize(SYS_BUS_DEVICE(&s->mmc[i]), &error_fatal);
        sysbus_mmio_map(SYS_BUS_DEVICE(&s->mmc[i]), 0, 0x04020000 + i * 0x1000);
        sysbus_connect_irq(SYS_BUS_DEVICE(&s->mmc[i]), 0, s->spi[35 + i]);
        DriveInfo *di = drive_get(IF_SD, 0, i);
        if (!di) continue;
        DeviceState *card = qdev_new(TYPE_SD_CARD);
        qdev_prop_set_drive_err(card, "drive", blk_by_legacy_dinfo(di), &error_fatal);
        qdev_realize_and_unref(card, qdev_get_child_bus(DEVICE(&s->mmc[i]), "sd-bus"), &error_fatal);
        if (i == 0) s->card = blk_by_legacy_dinfo(di);
        if (i == 2) s->level[4] &= ~(1u << 22);     /* the second slot */
    }

    object_initialize_child(OBJECT(m), "r-i2c", &s->r_i2c, TYPE_AW_I2C_SUN6I);
    sysbus_realize(SYS_BUS_DEVICE(&s->r_i2c), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(&s->r_i2c), 0, 0x07081400);
    sysbus_connect_irq(SYS_BUS_DEVICE(&s->r_i2c), 0, s->spi[105]);
    s->pmic = i2c_slave_create_simple(I2C_BUS(qdev_get_child_bus(DEVICE(&s->r_i2c), "i2c")), TYPE_PMIC, 0x34);
    i2c_slave_create_simple(I2C_BUS(qdev_get_child_bus(DEVICE(&s->r_i2c), "i2c")), TYPE_CLOCK, 0x51);

    object_initialize_child(OBJECT(m), "pit", &s->pit, TYPE_AW_A10_PIT);
    object_property_set_int(OBJECT(&s->pit), "clk0-freq", 32768, &error_fatal);
    object_property_set_int(OBJECT(&s->pit), "clk1-freq", 24000000, &error_fatal);
    sysbus_realize(SYS_BUS_DEVICE(&s->pit), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(&s->pit), 0, 0x03009000);
    sysbus_connect_irq(SYS_BUS_DEVICE(&s->pit), 0, s->spi[48]);
    sysbus_connect_irq(SYS_BUS_DEVICE(&s->pit), 1, s->spi[49]);

    object_initialize_child(OBJECT(m), "wdt", &s->wdt, TYPE_AW_WDT_SUN6I);
    sysbus_realize(SYS_BUS_DEVICE(&s->wdt), &error_fatal);
    sysbus_mmio_map_overlap(SYS_BUS_DEVICE(&s->wdt), 0, 0x03009000 + 0xa0, 1);

    object_initialize_child(OBJECT(m), "ehci", &s->ehci, TYPE_PLATFORM_EHCI);
    object_property_set_bool(OBJECT(&s->ehci), "companion-enable", true, &error_fatal);
    sysbus_realize(SYS_BUS_DEVICE(&s->ehci), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(&s->ehci), 0, USB_EHCI);
    sysbus_connect_irq(SYS_BUS_DEVICE(&s->ehci), 0, s->spi[26]);
    object_initialize_child(OBJECT(m), "ohci", &s->ohci, TYPE_SYSBUS_OHCI);
    object_property_set_str(OBJECT(&s->ohci), "masterbus", "usb-bus.0", &error_fatal);
    object_property_set_uint(OBJECT(&s->ohci), "num-ports", 1, &error_fatal);
    sysbus_realize(SYS_BUS_DEVICE(&s->ohci), &error_fatal);
    sysbus_mmio_map_overlap(SYS_BUS_DEVICE(&s->ohci), 0, USB_OHCI, 1);
    sysbus_connect_irq(SYS_BUS_DEVICE(&s->ohci), 0, s->spi[27]);

    s->con = graphic_console_init(NULL, 0, &sp_gfx, s);
    qemu_input_handler_register(DEVICE(s->cpu[0]), &sp_input);
    s->vsync = timer_new_ns(QEMU_CLOCK_VIRTUAL, vsync, s);
    timer_mod(s->vsync, NANOSECONDS_PER_SECOND);
    s->play = timer_new_ns(QEMU_CLOCK_VIRTUAL, play, s);
    timer_mod(s->play, NANOSECONDS_PER_SECOND);
    if (s->sound_file) s->sound = fopen(s->sound_file, "wb");
    qemu_register_reset(sp_reset, s);
}

static char *get_memory(Object *o, Error **e) { return g_strdup(SP(o)->memory); }
static void set_memory(Object *o, const char *v, Error **e) { SP(o)->memory = g_strdup(v); }
static char *get_wrong(Object *o, Error **e) { return g_strdup(SP(o)->wrong); }
static char *get_speed(Object *o, Error **e) { return g_strdup(SP(o)->speed); }
static void set_speed(Object *o, const char *v, Error **e) { SP(o)->speed = g_strdup(v); }
static void set_wrong(Object *o, const char *v, Error **e) { SP(o)->wrong = g_strdup(v); }

static char *get_sound(Object *o, Error **e) { return g_strdup(SP(o)->sound_file); }
static void set_sound(Object *o, const char *v, Error **e) { SP(o)->sound_file = g_strdup(v); }

static void sp_class(ObjectClass *c, const void *d)
{
    MachineClass *mc = MACHINE_CLASS(c);
    mc->desc = "Anbernic RG35XXSP (Allwinner H700)";
    mc->init = sp_init;
    mc->min_cpus = mc->max_cpus = mc->default_cpus = 4;
    mc->default_cpu_type = ARM_CPU_TYPE_NAME("cortex-a53");
    mc->default_ram_size = 1 * GiB;
    mc->default_ram_id = "dram";
    mc->block_default_type = IF_SD;
    mc->no_cdrom = mc->no_floppy = mc->no_parallel = 1;
    object_class_property_add_str(c, "chips", get_memory, set_memory);
    object_class_property_add_str(c, "sound", get_sound, set_sound);
    object_class_property_add_str(c, "speed", get_speed, set_speed);
    object_class_property_add_str(c, "wrong", get_wrong, set_wrong);
    object_class_property_add_bool(c, "adapter", get_adapter, set_adapter);
}

static const TypeInfo sp_types[] = {
    { .name = TYPE_PMIC, .parent = TYPE_I2C_SLAVE, .instance_size = sizeof(Pmic), .instance_init = pmic_init, .class_init = pmic_class },
    { .name = TYPE_CLOCK, .parent = TYPE_I2C_SLAVE, .instance_size = sizeof(ClockChip), .class_init = clock_class },
    { .name = TYPE_SP, .parent = TYPE_MACHINE, .instance_size = sizeof(Sp), .class_init = sp_class,
      .interfaces = arm_aarch64_machine_interfaces },
};
DEFINE_TYPES(sp_types)
