/* A device for QEMU 8.2: the half of a USB 3 hub that is for USB 3. QEMU's own usb-hub is one
 * for USB 1.1.
 *
 *   -device qemu-xhci,id=x,p2=4,p3=4 -device usb-hub3,id=h,bus=x.0,port=1 \
 *   -device usb-storage,bus=x.0,port=1.2,drive=d
 *
 * How to build QEMU with it: tools/os/README.md, "Hubs of USB 3". It was written from the
 * specification (Universal Serial Bus 3.2, chapter 10), and Linux's own driver works with it.
 *
 * Ports can be given as numbers, a bit for each: `stuck` has a device whose link does not come
 * up by itself, and only a warm reset helps; `dead` has one whose link never does, until the
 * port is switched off; `slow` takes 300 ms until its link is up, also after the hub has said
 * that a reset is done. It is as strict as it can be, and says on stderr what a driver must
 * not do.
 */
#include "qemu/osdep.h"
#include "qemu/error-report.h"
#include "qemu/module.h"
#include "qemu/timer.h"
#include "qapi/error.h"
#include "hw/qdev-properties.h"
#include "hw/usb.h"
#include "desc.h"
#include "qom/object.h"

#define PORTS 4
#define TYPE_HUB3 "usb-hub3"
OBJECT_DECLARE_SIMPLE_TYPE(Hub3, HUB3)

/* Features of a port, by their numbers in the specification. */
enum { RESET = 4, LINK = 5, POWER = 8, C_CONNECTION = 16, C_OVER = 19, C_RESET = 20, U1_TIME = 23, U2_TIME = 24,
       C_LINK = 25, C_CONFIG = 26, WAKE_MASK = 27, WARM_RESET = 28, C_WARM_RESET = 29 };
/* And its state. */
enum { CONNECTED = 1, ENABLED = 2, POWERED = 0x200 };
enum { CH_CONNECTION = 1, CH_RESET = 0x10, CH_WARM_RESET = 0x20, CH_LINK = 0x40 };
enum { U0 = 0, DISABLED = 4, DETECT = 5, INACTIVE = 6, POLLING = 7 };

typedef struct {
    USBPort port;
    Hub3 *hub;
    QEMUTimer *up;                      /* the link of a slow port */
    bool powered, enabled;
    int link;
    uint16_t changes;
} Port3;

struct Hub3 {
    USBDevice dev;
    USBEndpoint *news;
    Port3 ports[PORTS];
    int depth;                          /* as it was told, or -1 */
    uint32_t stuck, dead, slow;
};

static void complain(const char *what, int v)
{
    fprintf(stderr, "hub3: %s %d\n", what, v);
}

/* ------------------------------------------------------------------ what it says it is */

static const char *const texts[] = { "", "OMG", "Hub for USB 3", "1" };

static const USBDescIface iface = {
    .bNumEndpoints = 1,
    .bInterfaceClass = USB_CLASS_HUB,
    .eps = (USBDescEndpoint[]) {
        { .bEndpointAddress = USB_DIR_IN | 1, .bmAttributes = 0x13, .wMaxPacketSize = 2, .bInterval = 8, .wBytesPerInterval = 2 },
    },
};
static const USBDescDevice super = {
    .bcdUSB = 0x0300,
    .bDeviceClass = USB_CLASS_HUB,
    .bDeviceProtocol = 3,
    .bMaxPacketSize0 = 9,
    .bNumConfigurations = 1,
    .confs = (USBDescConfig[]) {
        { .bNumInterfaces = 1, .bConfigurationValue = 1, .bmAttributes = 0xe0, .nif = 1, .ifs = &iface },
    },
};
static const USBDesc description = {
    .id = { .idVendor = 0x1d6b, .idProduct = 0x0f3b, .bcdDevice = 0x0100, .iManufacturer = 1, .iProduct = 2, .iSerialNumber = 3 },
    .super = &super,
    .str = texts,
};

/* ------------------------------------------------------------------------------ ports */

static void change(Hub3 *h, Port3 *p, int what)
{
    p->changes |= what;
    usb_wakeup(h->news, 0);
}

static bool has(uint32_t mask, Port3 *p)
{
    return mask >> (p->port.index + 1) & 1;
}

/* A device is there and the port has power: do they get along? */
static void meet(Hub3 *h, Port3 *p, bool warm)
{
    bool there = p->port.dev && p->port.dev->attached && p->powered && p->link != DISABLED;

    p->enabled = false;
    timer_del(p->up);
    if (!there) {
        p->link = p->link == DISABLED ? DISABLED : DETECT;
    } else if (has(h->dead, p) || (has(h->stuck, p) && !warm)) {
        p->link = INACTIVE;
        change(h, p, CH_LINK);
    } else if (has(h->slow, p)) {
        p->link = POLLING;
        timer_mod(p->up, qemu_clock_get_ms(QEMU_CLOCK_VIRTUAL) + 300);
    } else {
        p->link = U0;
        p->enabled = true;
    }
}

static void on_up(void *opaque)
{
    Port3 *p = opaque;

    p->link = U0;
    p->enabled = true;
    usb_device_reset(p->port.dev);
    change(p->hub, p, CH_CONNECTION);
}

static void on_attach(USBPort *port)
{
    Hub3 *h = port->opaque;
    Port3 *p = &h->ports[port->index];

    if (p->powered && p->link != DISABLED) {
        meet(h, p, false);
        if (p->link != POLLING) {
            change(h, p, CH_CONNECTION);
        }
    }
}

static void on_detach(USBPort *port)
{
    Hub3 *h = port->opaque;
    Port3 *p = &h->ports[port->index];

    h->dev.port->ops->child_detach(h->dev.port, port->dev);
    p->enabled = false;
    timer_del(p->up);
    if (p->link != DISABLED) {
        p->link = DETECT;
        change(h, p, CH_CONNECTION);
    }
}

static void on_child_detach(USBPort *port, USBDevice *child)
{
    Hub3 *h = port->opaque;

    h->dev.port->ops->child_detach(h->dev.port, child);
}

static void on_wakeup(USBPort *port)
{
}

static void on_complete(USBPort *port, USBPacket *packet)
{
    Hub3 *h = port->opaque;

    h->dev.port->ops->complete(h->dev.port, packet);
}

static USBPortOps port_ops = {
    .attach = on_attach, .detach = on_detach, .child_detach = on_child_detach,
    .wakeup = on_wakeup, .complete = on_complete,
};

static USBDevice *hub3_find(USBDevice *dev, uint8_t address)
{
    Hub3 *h = HUB3(dev);

    for (int i = 0; i < PORTS; i++) {
        USBDevice *found = h->ports[i].enabled ? usb_find_device(&h->ports[i].port, address) : NULL;

        if (found) {
            return found;
        }
    }
    return NULL;
}

/* --------------------------------------------------------------------------- requests */

static bool ready(Hub3 *h)
{
    int is = 0;

    for (const char *c = h->dev.port->path; *c; c++) {
        is += *c == '.';
    }
    if (h->depth != is) {
        complain("it is used before it was told how deep it is; that would be", is);
    }
    if (!h->dev.configuration) {
        complain("it is used in configuration", h->dev.configuration);
    }
    return h->depth == is;
}

static bool set_feature(Hub3 *h, Port3 *p, int feature, int high)
{
    bool warm = feature == WARM_RESET;

    switch (feature) {
    case POWER:
        if (!p->powered) {
            p->powered = true;
            p->link = DETECT;
            meet(h, p, false);
            if (p->port.dev && p->port.dev->attached && p->link != POLLING) {
                change(h, p, CH_CONNECTION);
            }
        }
        return true;
    case RESET:
    case WARM_RESET:
        if (!p->powered || p->link == DISABLED) {
            complain("a port is reset that is switched off:", p->port.index + 1);
            return true;
        }
        if (p->port.dev && p->port.dev->attached) {
            meet(h, p, warm);
            if (p->enabled) {
                usb_device_reset(p->port.dev);
            }
        }
        change(h, p, CH_RESET | (warm ? CH_WARM_RESET : 0));
        return true;
    case LINK:
        if (high == DISABLED) {
            p->link = DISABLED;
            p->enabled = false;
            timer_del(p->up);
            fprintf(stderr, "hub3: port %d is switched off\n", p->port.index + 1);
        } else if (high == DETECT && p->link == DISABLED) {
            p->link = DETECT;
            meet(h, p, false);
            if (p->port.dev && p->port.dev->attached && p->link != POLLING) {
                change(h, p, CH_CONNECTION);
            }
        }
        return high <= DETECT;
    case U1_TIME:
    case U2_TIME:
    case WAKE_MASK:
        return true;
    }
    return false;
}

static bool clear_feature(Port3 *p, int feature)
{
    switch (feature) {
    case POWER:
        p->powered = p->enabled = false;
        p->link = DETECT;
        timer_del(p->up);
        return true;
    case C_CONNECTION:
        p->changes &= ~CH_CONNECTION;
        return true;
    case C_RESET:
        p->changes &= ~CH_RESET;
        return true;
    case C_WARM_RESET:
        p->changes &= ~CH_WARM_RESET;
        return true;
    case C_LINK:
        p->changes &= ~CH_LINK;
        return true;
    case C_OVER:
    case C_CONFIG:
        return true;
    }
    return false;                       /* 17 and 18 are of USB 2 */
}

static void hub3_control(USBDevice *dev, USBPacket *packet, int request, int value, int index, int length, uint8_t *data)
{
    Hub3 *h = HUB3(dev);
    int n = index & 0xff;
    Port3 *p = n >= 1 && n <= PORTS ? &h->ports[n - 1] : NULL;
    bool good = false;

    if (usb_desc_handle_control(dev, packet, request, value, index, length, data) >= 0) {
        return;
    }
    switch (request) {
    case 0xa006:                        /* what kind of hub is it? */
        if (value >> 8 == 0x2a) {
            uint8_t d[12] = { 12, 0x2a, PORTS, 0x09, 0, 10, 0, 1, 0, 0, 0, 0 };

            packet->actual_length = MIN(length, 12);
            memcpy(data, d, packet->actual_length);
            good = true;
        } else {
            complain("a description is asked for that only hubs of USB 2 have:", value >> 8);
        }
        break;
    case 0xa000:                        /* how is the hub? */
        memset(data, 0, 4);
        packet->actual_length = 4;
        good = true;
        break;
    case 0x200c:                        /* how many hubs are before it? */
        h->depth = value;
        good = value < 5;
        break;
    case 0xa300:                        /* how is this port? */
        if (p && value == 0 && ready(h)) {
            bool there = p->port.dev && p->port.dev->attached && p->powered && p->link == U0;
            int state = (there ? CONNECTED : 0) | (p->enabled ? ENABLED : 0) | p->link << 5 | (p->powered ? POWERED : 0);

            data[0] = state;
            data[1] = state >> 8;
            data[2] = p->changes;
            data[3] = p->changes >> 8;
            packet->actual_length = 4;
            good = true;
        }
        break;
    case 0x2303:                        /* do something with it */
        good = p && ready(h) && set_feature(h, p, value, index >> 8);
        break;
    case 0x2301:                        /* that was seen */
        good = p && ready(h) && clear_feature(p, value);
        break;
    }
    if (!good) {
        if (request >> 8 != 0xa3 || value != 2) {
            fprintf(stderr, "hub3: refused request %04x value %d index %d\n", request, value, index);
        }
        packet->status = USB_RET_STALL;
    }
}

static void hub3_data(USBDevice *dev, USBPacket *packet)
{
    Hub3 *h = HUB3(dev);
    uint8_t bits = 0;

    if (packet->pid != USB_TOKEN_IN || packet->ep->nr != 1) {
        packet->status = USB_RET_STALL;
        return;
    }
    for (int i = 0; i < PORTS; i++) {
        bits |= h->ports[i].changes ? 2 << i : 0;
    }
    if (bits) {
        usb_packet_copy(packet, &bits, 1);
    } else {
        packet->status = USB_RET_NAK;
    }
}

static void hub3_reset(USBDevice *dev)
{
    Hub3 *h = HUB3(dev);

    h->depth = -1;
    for (int i = 0; i < PORTS; i++) {
        h->ports[i].powered = h->ports[i].enabled = false;
        h->ports[i].link = DETECT;
        h->ports[i].changes = 0;
        timer_del(h->ports[i].up);
    }
}

static void hub3_realize(USBDevice *dev, Error **errp)
{
    Hub3 *h = HUB3(dev);

    if (dev->port->hubcount == 5) {
        error_setg(errp, "usb-hub3: too many hubs in a row");
        return;
    }
    usb_desc_create_serial(dev);
    usb_desc_init(dev);
    h->news = usb_ep_get(dev, USB_TOKEN_IN, 1);
    for (int i = 0; i < PORTS; i++) {
        h->ports[i].hub = h;
        h->ports[i].up = timer_new_ms(QEMU_CLOCK_VIRTUAL, on_up, &h->ports[i]);
        usb_register_port(usb_bus_from_device(dev), &h->ports[i].port, h, i, &port_ops, USB_SPEED_MASK_SUPER);
        usb_port_location(&h->ports[i].port, dev->port, i + 1);
    }
    hub3_reset(dev);
}

static void hub3_unrealize(USBDevice *dev)
{
    Hub3 *h = HUB3(dev);

    for (int i = 0; i < PORTS; i++) {
        usb_unregister_port(usb_bus_from_device(dev), &h->ports[i].port);
        timer_free(h->ports[i].up);
    }
}

static Property hub3_properties[] = {
    DEFINE_PROP_UINT32("stuck", Hub3, stuck, 0),
    DEFINE_PROP_UINT32("dead", Hub3, dead, 0),
    DEFINE_PROP_UINT32("slow", Hub3, slow, 0),
    DEFINE_PROP_END_OF_LIST(),
};

static void hub3_class_init(ObjectClass *class, void *data)
{
    DeviceClass *dc = DEVICE_CLASS(class);
    USBDeviceClass *uc = USB_DEVICE_CLASS(class);

    uc->realize = hub3_realize;
    uc->unrealize = hub3_unrealize;
    uc->product_desc = "Hub for USB 3";
    uc->usb_desc = &description;
    uc->find_device = hub3_find;
    uc->handle_attach = usb_desc_attach;
    uc->handle_reset = hub3_reset;
    uc->handle_control = hub3_control;
    uc->handle_data = hub3_data;
    dc->fw_name = "hub";
    device_class_set_props(dc, hub3_properties);
}

static const TypeInfo hub3_types[] = {
    { .name = TYPE_HUB3, .parent = TYPE_USB_DEVICE, .instance_size = sizeof(Hub3), .class_init = hub3_class_init },
};

DEFINE_TYPES(hub3_types)
