/* A device for QEMU 8.2: Intel's Volume Management Device, as it is in processors for
 * notebooks since 2020 (8086:9a0b). Disks and the ports that they are at do not stand on the
 * PCI bus then. They have a bus of their own, which can be reached only through this device:
 *
 *   -device vmd,id=v,addr=0e.0 -device pcie-root-port,id=p,bus=v,chassis=9,addr=6.0
 *   -device nvme,bus=p,drive=d,serial=x
 *
 * How to build QEMU with it: tools/os/README.md, "Disks behind Intel's VMD". It was written
 * from Intel's datasheet and what the driver of FreeBSD does, and Linux's own driver works
 * with it.
 *
 * BAR 0 has the configuration of what is behind, 1 MiB for each bus from `start` on; BAR 2
 * is the memory for it. BAR 4 has the table for the interrupts, and more memory after that.
 * A message of a device behind it does not go to a processor: the address says which row of
 * the table is meant, and what stands there is sent instead.
 *
 * It is as strict as it can be, and says on stderr what a driver must not do.
 */
#include "qemu/osdep.h"
#include "qemu/module.h"
#include "qemu/units.h"
#include "qapi/error.h"
#include "hw/pci/msix.h"
#include "hw/pci/pci_bus.h"
#include "hw/pci/pci_device.h"
#include "hw/pci/pci_host.h"
#include "hw/pci/pcie_host.h"
#include "hw/qdev-properties.h"
#include "qom/object.h"

#define ROWS 19
#define TABLE 0x0000
#define PENDING 0x1000
#define BEHIND 0x2000                   /* here the rest of BAR 4 begins */
#define BUSES (32 * MiB)
#define MEMORY1 (32 * MiB)
#define MEMORY2 (1 * MiB)

#define TYPE_VMD "vmd"
OBJECT_DECLARE_SIMPLE_TYPE(Vmd, VMD)
#define TYPE_VMD_HOST "vmd-host"
OBJECT_DECLARE_SIMPLE_TYPE(VmdHost, VMD_HOST)
#define TYPE_VMD_BUS "vmd-bus"

struct Vmd {
    PCIDevice parent;
    PCIBus *bus;
    uint8_t start;                      /* the number of the first bus: 0, 128 or 224 */
    bool high;                          /* BAR 2 can be above 4 GiB */
    MemoryRegion config, table, one, two;
    MemoryRegion mem, io;               /* what the devices behind take for theirs */
    MemoryRegion out, ram, messages;    /* and what they see of the computer */
    AddressSpace as;
};

/* QEMU lets only bridges be on a root bus that says whose it is, so ask this one instead. */
struct VmdHost {
    PCIHostState parent;
    Vmd *vmd;
};

static void complain(const char *what, uint64_t v)
{
    fprintf(stderr, "vmd: %s 0x%" PRIx64 "\n", what, v);
}

static bool allows(Vmd *s, int bit)
{
    return pci_get_word(s->parent.config + PCI_COMMAND) & bit;
}

/* ------------------------------------------------------ the configuration behind it */

static uint64_t config_read(void *opaque, hwaddr at, unsigned size)
{
    Vmd *s = opaque;
    PCIDevice *d = pci_find_device(s->bus, s->start + (at >> 20), (at >> 12) & 0xff);
    uint32_t off = at & 0xfff;

    if (!d) {
        return ~0ull;
    }
    return pci_host_config_read_common(d, off, pci_config_size(d), size);
}

static void config_write(void *opaque, hwaddr at, uint64_t v, unsigned size)
{
    Vmd *s = opaque;
    PCIDevice *d = pci_find_device(s->bus, s->start + (at >> 20), (at >> 12) & 0xff);
    uint32_t off = at & 0xfff;

    if (!d) {
        complain("written to the configuration of nobody at", at);
        return;
    }
    pci_host_config_write_common(d, off, pci_config_size(d), v, size);
}

static const MemoryRegionOps config_ops = {
    .read = config_read,
    .write = config_write,
    .endianness = DEVICE_LITTLE_ENDIAN,
    .valid = { .min_access_size = 1, .max_access_size = 4 },
};

/* ------------------------------------------------------------- what they send out */

static uint64_t message_read(void *opaque, hwaddr at, unsigned size)
{
    complain("a device behind it reads where messages go, at", at);
    return ~0ull;
}

static void message_write(void *opaque, hwaddr at, uint64_t v, unsigned size)
{
    Vmd *s = opaque;
    unsigned row = (at >> 12) & 0xff;

    if (row == 0 || row >= ROWS) {
        complain("a message for a row that is not for devices:", row);
        return;
    }
    if (!msix_enabled(&s->parent)) {
        complain("a message, and nobody has switched the table on, for row", row);
        return;
    }
    msix_notify(&s->parent, row);
}

static const MemoryRegionOps message_ops = {
    .read = message_read,
    .write = message_write,
    .endianness = DEVICE_LITTLE_ENDIAN,
    .valid = { .min_access_size = 4, .max_access_size = 4 },
};

static AddressSpace *seen_by(PCIBus *bus, void *opaque, int devfn)
{
    Vmd *s = opaque;

    return &s->as;
}

static const PCIIOMMUOps outward = { .get_address_space = seen_by };

static void line(void *opaque, int n, int level)
{
    if (level) {
        complain("a device behind it pulls an interrupt line, which goes nowhere:", n);
    }
}

static int which_line(PCIDevice *d, int pin)
{
    return pin;
}

/* --------------------------------------------------------------------- the device */

static void vmd_settle(Vmd *s)
{
    pcibus_t one = pci_get_bar_addr(&s->parent, 2);
    pcibus_t two = pci_get_bar_addr(&s->parent, 4);

    /* The devices behind have addresses of the computer, not places in the BAR. */
    memory_region_set_alias_offset(&s->one, one == PCI_BAR_UNMAPPED ? 0 : one);
    memory_region_set_alias_offset(&s->two, two == PCI_BAR_UNMAPPED ? 0 : two + BEHIND);
    memory_region_set_enabled(&s->ram, allows(s, PCI_COMMAND_MASTER));
}

static void vmd_config_write(PCIDevice *d, uint32_t at, uint32_t v, int size)
{
    Vmd *s = VMD(d);

    pci_default_write_config(d, at, v, size);
    if (ranges_overlap(at, size, PCI_COMMAND, 2) || ranges_overlap(at, size, PCI_BASE_ADDRESS_0, 24)) {
        vmd_settle(s);
    }
}

static void vmd_reset(DeviceState *dev)
{
    vmd_settle(VMD(dev));
}

static int vmd_bus_num(PCIBus *bus)
{
    return VMD_HOST(BUS(bus)->parent)->vmd->start;
}

static void vmd_realize(PCIDevice *d, Error **errp)
{
    Vmd *s = VMD(d);
    DeviceState *host;

    if (s->start != 0 && s->start != 128 && s->start != 224) {
        error_setg(errp, "vmd: the first bus is 0, 128 or 224");
        return;
    }
    pci_set_word(d->config + 0x40, 1);
    pci_set_word(d->config + 0x44, (s->start == 128 ? 1 : s->start == 224 ? 2 : 0) << 8);

    memory_region_init(&s->mem, OBJECT(s), "vmd-mem", UINT64_MAX);
    memory_region_init(&s->io, OBJECT(s), "vmd-io", 64 * KiB);
    memory_region_init_io(&s->config, OBJECT(s), &config_ops, s, "vmd-config", BUSES);
    memory_region_init_alias(&s->one, OBJECT(s), "vmd-one", &s->mem, 0, MEMORY1);
    memory_region_init(&s->table, OBJECT(s), "vmd-table", MEMORY2);
    memory_region_init_alias(&s->two, OBJECT(s), "vmd-two", &s->mem, 0, MEMORY2 - BEHIND);
    memory_region_add_subregion(&s->table, BEHIND, &s->two);
    pci_register_bar(d, 0, PCI_BASE_ADDRESS_MEM_TYPE_64, &s->config);
    pci_register_bar(d, 2, s->high ? PCI_BASE_ADDRESS_MEM_TYPE_64 : 0, &s->one);
    pci_register_bar(d, 4, PCI_BASE_ADDRESS_MEM_TYPE_64, &s->table);
    if (msix_init(d, ROWS, &s->table, 4, TABLE, &s->table, 4, PENDING, 0x80, errp)) {
        return;
    }
    for (int i = 0; i < ROWS; i++) {
        msix_vector_use(d, i);
    }

    memory_region_init(&s->out, OBJECT(s), "vmd-out", UINT64_MAX);
    memory_region_init_alias(&s->ram, OBJECT(s), "vmd-ram", get_system_memory(), 0, UINT64_MAX);
    memory_region_init_io(&s->messages, OBJECT(s), &message_ops, s, "vmd-messages", 1 * MiB);
    memory_region_add_subregion(&s->out, 0, &s->ram);
    memory_region_add_subregion_overlap(&s->out, 0xfee00000, &s->messages, 1);
    address_space_init(&s->as, &s->out, "vmd");

    host = qdev_new(TYPE_VMD_HOST);
    VMD_HOST(host)->vmd = s;
    s->bus = pci_root_bus_new(host, DEVICE(d)->id, &s->mem, &s->io, 0, TYPE_VMD_BUS);
    s->bus->address_space_mem = &s->mem;
    PCI_HOST_BRIDGE(host)->bus = s->bus;
    pci_bus_irqs(s->bus, line, s, PCI_NUM_PINS);
    pci_bus_map_irqs(s->bus, which_line);
    pci_setup_iommu(s->bus, &outward, s);
    sysbus_realize_and_unref(SYS_BUS_DEVICE(host), errp);
}

static Property vmd_properties[] = {
    DEFINE_PROP_UINT8("start", Vmd, start, 224),
    DEFINE_PROP_BOOL("high", Vmd, high, false),
    DEFINE_PROP_END_OF_LIST(),
};

static void vmd_class_init(ObjectClass *class, void *data)
{
    DeviceClass *dc = DEVICE_CLASS(class);
    PCIDeviceClass *pc = PCI_DEVICE_CLASS(class);

    pc->realize = vmd_realize;
    pc->config_write = vmd_config_write;
    pc->vendor_id = 0x8086;
    pc->device_id = 0x9a0b;
    pc->class_id = PCI_CLASS_STORAGE_RAID;
    pc->revision = 0;
    dc->desc = "Intel's Volume Management Device";
    dc->hotpluggable = false;
    dc->reset = vmd_reset;
    device_class_set_props(dc, vmd_properties);
}

static void vmd_bus_class_init(ObjectClass *class, void *data)
{
    PCI_BUS_CLASS(class)->bus_num = vmd_bus_num;
}

static const char *vmd_host_path(PCIHostState *host, PCIBus *bus)
{
    return "0001:e0";
}

static void vmd_host_class_init(ObjectClass *class, void *data)
{
    DEVICE_CLASS(class)->user_creatable = false;
    PCI_HOST_BRIDGE_CLASS(class)->root_bus_path = vmd_host_path;
}

static const TypeInfo vmd_types[] = {
    {
        .name = TYPE_VMD, .parent = TYPE_PCI_DEVICE, .instance_size = sizeof(Vmd),
        .class_init = vmd_class_init,
        .interfaces = (InterfaceInfo[]) { { INTERFACE_CONVENTIONAL_PCI_DEVICE }, { } },
    },
    { .name = TYPE_VMD_BUS, .parent = TYPE_PCIE_BUS, .class_init = vmd_bus_class_init },
    { .name = TYPE_VMD_HOST, .parent = TYPE_PCI_HOST_BRIDGE, .instance_size = sizeof(VmdHost),
      .class_init = vmd_host_class_init },
};

DEFINE_TYPES(vmd_types)
