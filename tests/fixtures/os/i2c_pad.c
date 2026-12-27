/* Two devices for QEMU 8.2: Intel's Serial IO I2C, a PCI device with Synopsys' DesignWare
 * controller in it, and a touchpad that speaks HID over I2C on its bus. How to build QEMU with
 * them, and what else belongs to it: tools/touchpad/README.md.
 *
 *   -device lpss-i2c,id=l0,addr=15.0,multifunction=on -device lpss-i2c,id=l1,addr=15.1
 *   -chardev socket,id=c,path=pad.sock,server=on,wait=off
 *   -device i2c-hid-pad,bus=l1.0,address=0x15,chardev=c,rdesc=FILE,irq=10
 *
 * Whoever plays the fingers writes lines to the socket: "R 04 03 ..." is a message of the
 * touchpad, its number and its bytes in hexadecimal; "M ..." the same as long as it was not
 * told to tell of fingers; "S" asks how it is. What a driver must not do is on stderr.
 */
#include "qemu/osdep.h"
#include "qemu/module.h"
#include "qemu/log.h"
#include "qemu/timer.h"
#include "qapi/error.h"
#include "hw/i2c/i2c.h"
#include "hw/isa/isa.h"
#include "hw/irq.h"
#include "hw/pci/pci_device.h"
#include "hw/qdev-properties.h"
#include "hw/qdev-properties-system.h"
#include "chardev/char-fe.h"
#include "qom/object.h"

#define FIFO 64

/* ------------------------------------------------------------------ controller */

#define TYPE_LPSS "lpss-i2c"
OBJECT_DECLARE_SIMPLE_TYPE(Lpss, LPSS)

struct Lpss {
    PCIDevice parent;
    MemoryRegion mr;
    I2CBus *bus;
    uint32_t r[0x400 / 4];
    uint16_t tx[FIFO]; int txn;
    uint8_t rx[FIFO]; int rxn;
    uint32_t raw, abrt;
    int busy;       /* 0 idle, 1 writing, 2 reading */
};

#define RX_UNDER 1
#define RX_OVER 2
#define RX_FULL 4
#define TX_OVER 8
#define TX_EMPTY 0x10
#define TX_ABRT 0x40
#define ACTIVITY 0x100
#define STOP_DET 0x200
#define START_DET 0x400

static bool lpss_on(Lpss *s) { return s->r[0x6c / 4] & 1; }

static uint32_t lpss_raw(Lpss *s)
{
    uint32_t v = s->raw & ~(RX_FULL | TX_EMPTY);
    if (lpss_on(s)) {
        if (s->rxn > (s->r[0x38 / 4] & 0xff)) v |= RX_FULL;
        if (s->txn <= (s->r[0x3c / 4] & 0xff)) v |= TX_EMPTY;
    }
    return v;
}

static void lpss_irq(Lpss *s)
{
    pci_set_irq(PCI_DEVICE(s), (lpss_raw(s) & s->r[0x30 / 4]) != 0);
}

static void lpss_abort(Lpss *s, uint32_t why)
{
    if (s->busy) i2c_end_transfer(s->bus);
    s->busy = 0;
    s->txn = 0;
    s->abrt |= why;
    s->raw |= TX_ABRT | STOP_DET;
}

static void lpss_run(Lpss *s)
{
    while (lpss_on(s) && s->txn && !(s->raw & TX_ABRT)) {
        uint16_t w = s->tx[0];
        int want = (w & 0x100) ? 2 : 1;
        if (want == 2 && s->rxn == FIFO) break;
        memmove(s->tx, s->tx + 1, --s->txn * 2);
        if (s->busy != want || (w & 0x400)) {
            s->raw |= START_DET | ACTIVITY;
            if (i2c_start_transfer(s->bus, s->r[4 / 4] & 0x7f, want == 2)) {
                s->busy = 0;
                lpss_abort(s, 1);
                break;
            }
            s->busy = want;
        }
        if (want == 2) s->rx[s->rxn++] = i2c_recv(s->bus);
        else if (i2c_send(s->bus, w & 0xff)) { lpss_abort(s, 8); break; }
        if (w & 0x200) {
            i2c_end_transfer(s->bus);
            s->busy = 0;
            s->raw |= STOP_DET;
        }
    }
    lpss_irq(s);
}

static void lpss_off(Lpss *s)
{
    if (s->busy) i2c_end_transfer(s->bus);
    s->busy = s->txn = s->rxn = 0;
}

static void lpss_complain(Lpss *s, const char *what, hwaddr at)
{
    fprintf(stderr, "lpss-i2c: %s at %x\n", what, (int)at);
}

static uint64_t lpss_read(void *opaque, hwaddr at, unsigned size)
{
    Lpss *s = opaque;
    uint32_t v = s->r[(at & 0x3ff) / 4];
    if (at >= 0x400) return 0;
    if (at < 0x200 && s->r[0x204 / 4] != 7) return 0xffffffff;
    if ((pci_get_word(PCI_DEVICE(s)->config + 0x84) & 3) != 0) return 0xffffffff;
    if (size != 4) lpss_complain(s, "read of another size", at);
    switch (at) {
    case 0x10:
        v = 0;
        if (s->rxn) { v = s->rx[0]; memmove(s->rx, s->rx + 1, --s->rxn); lpss_run(s); }
        else { s->raw |= RX_UNDER; lpss_complain(s, "read of nothing", at); }
        break;
    case 0x2c: v = lpss_raw(s) & s->r[0x30 / 4]; break;
    case 0x34: v = lpss_raw(s); break;
    case 0x40: v = 1; s->raw = 0; s->abrt = 0; lpss_run(s); break;
    case 0x44: s->raw &= ~RX_UNDER; break;
    case 0x48: s->raw &= ~RX_OVER; break;
    case 0x4c: s->raw &= ~TX_OVER; break;
    case 0x54: s->raw &= ~TX_ABRT; s->abrt = 0; lpss_run(s); break;
    case 0x5c: s->raw &= ~ACTIVITY; break;
    case 0x60: s->raw &= ~STOP_DET; break;
    case 0x64: s->raw &= ~START_DET; break;
    case 0x70: v = (s->busy || s->txn ? 0x21 : 0) | (s->txn < FIFO ? 2 : 0) | (s->txn ? 0 : 4) | (s->rxn ? 8 : 0) | (s->rxn == FIFO ? 16 : 0); break;
    case 0x74: v = s->txn; break;
    case 0x78: v = s->rxn; break;
    case 0x80: v = s->abrt; break;
    case 0x9c: v = s->r[0x6c / 4] & 1; break;
    case 0xf4: v = (FIFO - 1) << 16 | (FIFO - 1) << 8 | 0xee; break;
    case 0xf8: v = 0x3131312a; break;
    case 0xfc: v = 0x44570140; break;
    case 0x2fc: v = 0x100; break;
    }
    lpss_irq(s);
    return v;
}

static void lpss_write(void *opaque, hwaddr at, uint64_t v, unsigned size)
{
    Lpss *s = opaque;
    if (at >= 0x400) return;
    if (size != 4) lpss_complain(s, "write of another size", at);
    if (at < 0x200 && s->r[0x204 / 4] != 7) { lpss_complain(s, "write while in reset", at); return; }
    if (at == 0x10) {
        if (!lpss_on(s)) { lpss_complain(s, "data while off", at); return; }
        if (s->raw & TX_ABRT) return;
        if (s->txn == FIFO) { lpss_complain(s, "too many orders", at); s->raw |= TX_OVER; return; }
        s->tx[s->txn++] = v;
        lpss_run(s);
        return;
    }
    if (lpss_on(s) && (at == 0 || at == 4 || (at >= 0x14 && at <= 0x20) || at == 0x7c)) { lpss_complain(s, "write while on", at); return; }
    s->r[at / 4] = v;
    if (at == 0x6c) {
        if (v & 2) { lpss_abort(s, 1 << 16); s->r[at / 4] &= ~2; }
        if (!(v & 1)) lpss_off(s);
    }
    if (at == 0x204 && v != 7) { lpss_off(s); memset(s->r, 0, 0x200); s->raw = s->abrt = 0; }
    lpss_run(s);
}

static const MemoryRegionOps lpss_ops = {
    .read = lpss_read, .write = lpss_write, .endianness = DEVICE_LITTLE_ENDIAN,
    .valid = { .min_access_size = 1, .max_access_size = 8 }, .impl = { .min_access_size = 1, .max_access_size = 8 },
};

static void lpss_realize(PCIDevice *d, Error **errp)
{
    Lpss *s = LPSS(d);
    int pm;
    memory_region_init_io(&s->mr, OBJECT(s), &lpss_ops, s, "lpss-i2c", 0x1000);
    pci_register_bar(d, 0, PCI_BASE_ADDRESS_SPACE_MEMORY | PCI_BASE_ADDRESS_MEM_TYPE_64, &s->mr);
    d->config[PCI_INTERRUPT_PIN] = 1;
    pm = pci_add_capability(d, PCI_CAP_ID_PM, 0x80, PCI_PM_SIZEOF, errp);
    if (pm < 0) return;
    pci_set_word(d->config + pm + PCI_PM_PMC, 3);
    pci_set_word(d->wmask + pm + PCI_PM_CTRL, PCI_PM_CTRL_STATE_MASK);
    pci_set_word(d->config + pm + PCI_PM_CTRL, 3);
    s->bus = i2c_init_bus(DEVICE(d), NULL);
}

static void lpss_class(ObjectClass *c, void *data)
{
    PCIDeviceClass *k = PCI_DEVICE_CLASS(c);
    k->realize = lpss_realize;
    k->vendor_id = 0x8086;
    k->device_id = 0xa0e9;
    k->revision = 0x20;
    k->class_id = 0x0c80;
    DEVICE_CLASS(c)->user_creatable = true;
}

/* ------------------------------------------------------------------ touchpad */

#define TYPE_PAD "i2c-hid-pad"
OBJECT_DECLARE_SIMPLE_TYPE(Pad, PAD)
#define QUEUE 256

struct Pad {
    I2CSlave parent;
    CharBackend chr;
    char *file;
    uint32_t irqn;
    uint32_t mode_report;
    uint32_t vendor, product;
    bool silent;    /* no interrupt line at all */
    qemu_irq irq;
    uint8_t *rdesc; gsize rlen;
    uint8_t wr[1024]; int wn;
    uint8_t out[1024]; int on, at;
    bool from_queue;
    uint8_t q[QUEUE][72]; int ql[QUEUE]; int qh, qn;
    uint8_t feat[256][300]; int flen[256];
    int power, resets, dropped, reads, empties;
    char line[512]; int ln;
};

static void pad_irq(Pad *s) { if (!s->silent) qemu_set_irq(s->irq, s->qn > 0); }

static void pad_push(Pad *s, const uint8_t *b, int n)
{
    int i = (s->qh + s->qn) % QUEUE;
    if (s->qn == QUEUE) { s->dropped++; return; }
    if (n) { s->q[i][0] = n + 2; s->q[i][1] = 0; memcpy(s->q[i] + 2, b, n); }
    else { s->q[i][0] = s->q[i][1] = 0; }
    s->ql[i] = n + 2;
    s->qn++;
    pad_irq(s);
}

static void put16(uint8_t *b, int v) { b[0] = v; b[1] = v >> 8; }

static void pad_command(Pad *s)
{
    uint8_t *c = s->wr + 2;
    int op = c[1] & 15, id = c[0] & 15, at = 2;
    if (id == 15) id = c[at++];
    fprintf(stderr, "i2c-hid-pad: order");
    for (int k = 0; k < s->wn && k < 24; k++) fprintf(stderr, " %02x", s->wr[k]);
    fprintf(stderr, "\n");
    if (op == 1) {
        s->resets++; s->qn = 0; memset(s->feat[s->mode_report], 0, 8);
        pad_push(s, NULL, 0);
    } else if (op == 8) s->power = c[0] & 3;
    else if (op == 3) {
        int n = c[at + 2] | c[at + 3] << 8;
        /* 2 bytes of the data register, 2 of the length, the number, the data */
        if (n - 3 > 0 && n - 3 <= 256) { memcpy(s->feat[id], c + at + 5, n - 3); s->flen[id] = n - 3; }
        fprintf(stderr, "i2c-hid-pad: set %d: %02x %02x (%d bytes)\n", id, s->feat[id][0], s->feat[id][1], n - 3);
    }
}

static int pad_event(I2CSlave *i, enum i2c_event e)
{
    Pad *s = PAD(i);
    if (e == I2C_START_SEND) s->wn = 0;
    if (e == I2C_START_RECV) {
        int reg = s->wn >= 2 ? s->wr[0] | s->wr[1] << 8 : -1;
        s->at = s->on = 0; s->from_queue = false;
        memset(s->out, 0, sizeof s->out);
        if (reg == 1) {
            const int w[] = {30, 0x100, s->rlen, 2, 3, 64, 4, 0, 5, 6, s->vendor, s->product, 1};
            for (int k = 0; k < 13; k++) put16(s->out + 2 * k, w[k]);
            s->on = 30;
        } else if (reg == 2) { memcpy(s->out, s->rdesc, s->rlen); s->on = s->rlen; }
        else if (reg == 5 && s->wn >= 6 && (s->wr[3] & 15) == 2) {
            int id = s->wr[2] & 15;
            if (id == 15) id = s->wr[4];
            fprintf(stderr, "i2c-hid-pad: question");
            for (int k = 0; k < s->wn && k < 24; k++) fprintf(stderr, " %02x", s->wr[k]);
            fprintf(stderr, "\n");
            put16(s->out, 3 + s->flen[id]); s->out[2] = id;
            memcpy(s->out + 3, s->feat[id], s->flen[id]);
            s->on = 3 + s->flen[id];
        } else if (reg < 0) {
            s->reads++;
            if (s->qn) { memcpy(s->out, s->q[s->qh], s->ql[s->qh]); s->on = s->ql[s->qh]; s->from_queue = true; }
            else s->empties++;
        }
        s->wn = 0;
    }
    if (e == I2C_FINISH) {
        if (s->from_queue) { s->qh = (s->qh + 1) % QUEUE; s->qn--; s->from_queue = false; pad_irq(s); }
        else if (s->wn >= 4 && (s->wr[0] | s->wr[1] << 8) == 5) pad_command(s);
        s->wn = 0;
    }
    return 0;
}

static int pad_send(I2CSlave *i, uint8_t b) { Pad *s = PAD(i); if (s->wn < sizeof s->wr) s->wr[s->wn++] = b; return 0; }
static uint8_t pad_recv(I2CSlave *i) { Pad *s = PAD(i); return s->at < sizeof s->out ? s->out[s->at++] : 0; }

static int pad_can(void *o) { return 512; }
static void pad_line(Pad *s)
{
    uint8_t b[64]; int n = 0;
    char *p = s->line + 1, *end;
    if (s->line[0] == 'S') {
        char t[200];
        int k = snprintf(t, sizeof t, "mode %d power %d resets %d waiting %d dropped %d reads %d empties %d\n",
                 s->feat[s->mode_report][0], s->power, s->resets, s->qn, s->dropped, s->reads, s->empties);
        qemu_chr_fe_write_all(&s->chr, (uint8_t *)t, k);
        return;
    }
    if (s->line[0] != 'R' && s->line[0] != 'M') return;
    while (n < 64) { long v = strtol(p, &end, 16); if (end == p) break; b[n++] = v; p = end; }
    if ((s->line[0] == 'R') != (s->feat[s->mode_report][0] == 3) || s->power) { s->dropped++; return; }
    pad_push(s, b, n);
}
static void pad_bytes(void *o, const uint8_t *b, int n)
{
    Pad *s = o;
    for (int i = 0; i < n; i++) {
        if (b[i] == '\n') { s->line[s->ln] = 0; pad_line(s); s->ln = 0; }
        else if (s->ln < sizeof s->line - 1) s->line[s->ln++] = b[i];
    }
}

static void pad_realize(DeviceState *d, Error **errp)
{
    Pad *s = PAD(d);
    gchar *t = NULL;
    if (!s->file || !g_file_get_contents(s->file, (gchar **)&t, &s->rlen, NULL)) { error_setg(errp, "rdesc?"); return; }
    s->rdesc = (uint8_t *)t;
    s->irq = isa_get_irq(NULL, s->irqn);
    for (int i = 0; i < 256; i++) s->flen[i] = 1;
    s->flen[s->mode_report] = 2;
    s->feat[2][0] = 0x15;
    s->flen[6] = 256; memset(s->feat[6], 0x5a, 256);
    qemu_chr_fe_set_handlers(&s->chr, pad_can, pad_bytes, NULL, NULL, s, NULL, true);
}

static Property pad_props[] = {
    DEFINE_PROP_CHR("chardev", Pad, chr),
    DEFINE_PROP_STRING("rdesc", Pad, file),
    DEFINE_PROP_UINT32("irq", Pad, irqn, 10),
    DEFINE_PROP_UINT32("mode-report", Pad, mode_report, 3),
    DEFINE_PROP_UINT32("vendor", Pad, vendor, 0x04f3),
    DEFINE_PROP_UINT32("product", Pad, product, 0x309f),
    DEFINE_PROP_BOOL("silent", Pad, silent, false),
    DEFINE_PROP_END_OF_LIST(),
};

static void pad_class(ObjectClass *c, void *data)
{
    I2CSlaveClass *k = I2C_SLAVE_CLASS(c);
    k->event = pad_event; k->send = pad_send; k->recv = pad_recv;
    DEVICE_CLASS(c)->realize = pad_realize;
    device_class_set_props(DEVICE_CLASS(c), pad_props);
}

static const TypeInfo types[] = {
    { .name = TYPE_LPSS, .parent = TYPE_PCI_DEVICE, .instance_size = sizeof(Lpss), .class_init = lpss_class,
      .interfaces = (InterfaceInfo[]) { { INTERFACE_CONVENTIONAL_PCI_DEVICE }, { } } },
    { .name = TYPE_PAD, .parent = TYPE_I2C_SLAVE, .instance_size = sizeof(Pad), .class_init = pad_class },
};
DEFINE_TYPES(types)
