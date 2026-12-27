/* A device for QEMU 9.2: a card on PCI whose inside is another program, over TCP, such as
 * pci_wifi.omg. tools/wifi/README.md says how to build QEMU with it. Little-endian messages:
 * u32 what, u32 length, u64 address, then `length` bytes where noted.
 *   to the program:   1 read BAR0 (length, no bytes), 2 write BAR0 (bytes), 3 answer to a DMA
 *                     read (bytes)
 *   from the program: 1 answer to a read (bytes), 3 DMA read (no bytes), 4 DMA write (bytes),
 *                     5 interrupt
 */
#include "qemu/osdep.h"
#include "hw/pci/pci.h"
#include "hw/pci/msi.h"
#include "hw/pci/pcie.h"
#include "hw/qdev-properties.h"
#include "qom/object.h"
#include "qemu/module.h"
#include "qemu/main-loop.h"
#include "qemu/sockets.h"
#include "qapi/error.h"

#define TYPE_WIRE "pci-wire"
OBJECT_DECLARE_SIMPLE_TYPE(WireState, WIRE)
struct WireState {
    PCIDevice pdev;
    MemoryRegion mmio;
    uint16_t port, vendor, device, subvendor, subdevice;
    uint8_t rev;
    int fd;
};
struct head { uint32_t what, len; uint64_t at; } QEMU_PACKED;

static void all(int fd, void *b, size_t n, bool out)
{
    char *p = b;
    while (n) {
        ssize_t r = out ? send(fd, p, n, MSG_NOSIGNAL) : recv(fd, p, n, 0);
        if (r < 0 && errno == EINTR) continue;
        if (r <= 0) { fprintf(stderr, "pci-wire: the other side is gone\n"); exit(3); }
        p += r; n -= r;
    }
}
static void put(WireState *s, uint32_t what, uint64_t at, void *b, uint32_t len, bool bytes)
{
    struct head h = { what, len, at };
    all(s->fd, &h, sizeof(h), true);
    if (bytes) all(s->fd, b, len, true);
}
/* One message. Returns true for the answer to a read, which goes to *v. */
static bool one(WireState *s, uint64_t *v)
{
    struct head h;
    all(s->fd, &h, sizeof(h), false);
    if (h.what == 1) { *v = 0; all(s->fd, v, h.len, false); return true; }
    if (h.what == 3) {
        g_autofree void *b = g_malloc0(h.len + 1);
        if (pci_dma_read(&s->pdev, h.at, b, h.len)) fprintf(stderr, "pci-wire: DMA read at %lx failed\n", (long)h.at);
        put(s, 3, h.at, b, h.len, true);
    } else if (h.what == 4) {
        g_autofree void *b = g_malloc0(h.len + 1);
        all(s->fd, b, h.len, false);
        if (pci_dma_write(&s->pdev, h.at, b, h.len)) fprintf(stderr, "pci-wire: DMA write at %lx failed\n", (long)h.at);
    } else if (h.what == 5) {
        if (msi_enabled(&s->pdev)) msi_notify(&s->pdev, 0);
        else { pci_set_irq(&s->pdev, 1); pci_set_irq(&s->pdev, 0); }
    }
    return false;
}
/* A processor that has read a register in the meantime may have taken what there was. */
static void ready(void *o)
{
    WireState *s = o; uint64_t v; char c;
    if (recv(s->fd, &c, 1, MSG_PEEK | MSG_DONTWAIT) < 0) return;
    one(s, &v);
}
static uint64_t rd(void *o, hwaddr at, unsigned n)
{
    WireState *s = o; uint64_t v;
    put(s, 1, at, NULL, n, false);
    while (!one(s, &v)) { }
    return v;
}
static void wr(void *o, hwaddr at, uint64_t v, unsigned n) { put(o, 2, at, &v, n, true); }
static const MemoryRegionOps ops = { .read = rd, .write = wr, .endianness = DEVICE_LITTLE_ENDIAN,
    .valid = { .min_access_size = 1, .max_access_size = 8 }, .impl = { .min_access_size = 1, .max_access_size = 8 } };

static void realize(PCIDevice *p, Error **errp)
{
    WireState *s = WIRE(p);
    struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons(s->port), .sin_addr.s_addr = htonl(INADDR_LOOPBACK) };
    int on = 1;
    pci_config_set_vendor_id(p->config, s->vendor);
    pci_config_set_device_id(p->config, s->device);
    pci_set_word(p->config + PCI_SUBSYSTEM_VENDOR_ID, s->subvendor);
    pci_set_word(p->config + PCI_SUBSYSTEM_ID, s->subdevice);
    p->config[PCI_REVISION_ID] = s->rev;
    pci_config_set_interrupt_pin(p->config, 1);
    if (pci_bus_is_express(pci_get_bus(p))) {
        if (pcie_endpoint_cap_init(p, 0x40) < 0) { error_setg(errp, "no capability"); return; }
    }
    if (msi_init(p, 0xd0, 1, true, false, errp)) return;
    s->fd = socket(AF_INET, SOCK_STREAM, 0);
    if (connect(s->fd, (struct sockaddr *)&a, sizeof(a))) { error_setg_errno(errp, errno, "port %d", s->port); return; }
    setsockopt(s->fd, IPPROTO_TCP, TCP_NODELAY, &on, sizeof(on));
    qemu_set_fd_handler(s->fd, ready, NULL, s);
    memory_region_init_io(&s->mmio, OBJECT(s), &ops, s, "wire", 0x4000);
    pci_register_bar(p, 0, PCI_BASE_ADDRESS_SPACE_MEMORY | PCI_BASE_ADDRESS_MEM_TYPE_64, &s->mmio);
}
static const Property props[] = {
    DEFINE_PROP_UINT16("port", WireState, port, 0),
    DEFINE_PROP_UINT16("vendor", WireState, vendor, 0x8086),
    DEFINE_PROP_UINT16("device", WireState, device, 0xa0f0),
    DEFINE_PROP_UINT16("subvendor", WireState, subvendor, 0x8086),
    DEFINE_PROP_UINT16("subdevice", WireState, subdevice, 0x02a4),
    DEFINE_PROP_UINT8("rev", WireState, rev, 0x20),
};
static void init_class(ObjectClass *k, void *data)
{
    PCIDeviceClass *c = PCI_DEVICE_CLASS(k);
    c->realize = realize;
    c->vendor_id = 0x8086; c->device_id = 0xa0f0; c->class_id = PCI_CLASS_NETWORK_OTHER;
    device_class_set_props(DEVICE_CLASS(k), props);
}
static const TypeInfo info = { .name = TYPE_WIRE, .parent = TYPE_PCI_DEVICE, .instance_size = sizeof(WireState),
    .class_init = init_class, .interfaces = (InterfaceInfo[]) { { INTERFACE_PCIE_DEVICE }, { } } };
static void reg(void) { type_register_static(&info); }
type_init(reg)
