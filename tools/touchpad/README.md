# Touchpads

`omg-touchpad` drives the touchpads of newer notebooks: moving, tapping, clicking, dragging, and scrolling with two fingers, up and down or to the sides. It is a service of OMG OS, and the command that asks it:

```
$ omg-touchpad
ELAN1200: works, 102 x 70 mm
```

**One real touchpad has been tried:** the ELAN1200 (04F3:309F) of an Asus X1500E, on 27 December 2026, for 20 minutes. Moving, clicking left and right, dragging, and scrolling up and down with two fingers worked. Everything else, scrolling to the sides among it, was tested with controllers and touchpads that programs imitate, which is what [Trying it](#trying-it) is about.

Older touchpads are a mouse on PS/2, some others one on USB, and need none of this. Newer ones are on I2C, a bus with two wires on the board that chips of Intel's and AMD's drive. They speak the protocol of USB keyboards and mice there ("HID over I2C"), and tell where each finger is ("precision touchpad"). What that means for the pointer is left to the system.

## How it works

| File | What it does |
| ---- | ------------ |
| [`../power/pointing.omg`](../power/pointing.omg) | Finds the touchpads in the tables of the firmware, and switches them on. Part of `omg-power`, because the tables are procs that somebody has to run |
| [`touchpad.omg`](touchpad.omg) | The service and the command: asks `omg-power` at `/run/power`, reads the settings, writes to `/dev/input/event1` what a mouse would say |
| [`service.omg`](service.omg) | All touchpads of a computer, and trying again when one does not answer |
| [`lpss.omg`](lpss.omg) | Wakes Intel's controller on the PCI bus and finds a place for its registers |
| [`controller.omg`](controller.omg) | The controller itself, Synopsys' DesignWare I2C: writes and reads bytes |
| [`hid.omg`](hid.omg) | The protocol of the touchpad: reset, its description, its messages, what can be set |
| [`reports.omg`](reports.omg) | Reads the description of its messages: which bits are which finger |
| [`frames.omg`](frames.omg) | Puts messages together until all fingers are there, in mm |
| [`hand.omg`](hand.omg) | What the fingers mean |
| [`pad.omg`](pad.omg) | One touchpad with all of these |
| [`wishes.omg`](wishes.omg) | How whoever has logged in wants it to be |

It is an ordinary program with checked memory, and the kernel knows nothing of touchpads. It has learned one thing for this: what root writes to `/dev/input/event1` counts as coming from a mouse. The reasons are in [decision 44](../../docs/adr/0044-touchpads-as-a-program.md).

There are no interrupts for programs that would say when a finger moves. So it asks: again at once after each piece of news, every 3 ms while fingers are there, and 40 times a second when nobody has touched it for two seconds.

## Settings

Each user has their own, on the page "Touchpad" of the [settings](../apps/settings/README.md). `/etc/touchpad.toml` says how it is for the login screen, and for those who have chosen nothing. This is what happens without the file:

```toml
tap = true         # a short touch is a click
natural = true     # what is on the screen goes where the fingers go
speed = 5          # from 1 to 10
typing = true      # what touches it while somebody types does not count
```

The settings of a user are in a file of theirs, which a program that runs as root had better not read. So their window server connects to `/run/touchpad.sock` and says in a line of JSON what they want ([`wishes.omg`](wishes.omg)). That counts at once, and for as long as the connection lasts: when somebody logs out, the next one finds the touchpad as it always is. The service lets in root and who is logged in at the computer (`/run/login/UID`), and takes nothing but these four. `/run/touchpad` tells everybody which touchpads there are and how they are without a wish.

## When a touchpad does not work

`/var/log/touchpad.log` has what the tables say, the address of the controller, the description of the touchpad with its messages, and the first 24 messages. That is enough to imitate it here. On a [stick for a first try](../os/stick/README.md) it is in the report, as `LOGS\TOUCHPAD.TXT`.

| What the log says | What it means |
| ----------------- | ------------- |
| `there is no touchpad on a bus of the board` | The tables name none, or one that is not HID over I2C |
| `there is no device 0000:00:15.1 on the PCI bus` | The controller is switched off, perhaps in the settings of the firmware |
| `device 15 does not answer` | (the number is hexadecimal) It has no power, or its reset is held. Some boards need a pin set that this does not know |
| `it does not tell of fingers` | It says what a mouse would do, and is used as one |

## Trying it

[`tests/touchpad.sh`](../../tests/touchpad.sh) needs no touchpad and no OMG OS. [`pretend.omg`](../../tests/touchpad/pretend.omg) imitates the controller with its registers and a touchpad behind it, and complains about everything that a driver must not do. [`driver.omg`](../../tests/touchpad/driver.omg) has 19 kinds: with one finger in each message or with all, ones that are slow, silent, say everything twice, forget what they were told or are only a mouse, a touch screen, nobody at all, and controllers that are asleep, have no place for their registers, are out of reach or stop in the middle. [`hurt.omg`](../../tests/touchpad/hurt.omg) damages their descriptions at random.

Beyond that it was compared with Linux, by hand, in a virtual computer. QEMU has neither the controller nor a touchpad for it. [`i2c_pad.c`](../../tests/fixtures/os/i2c_pad.c) is both. It has to be built into QEMU, so no test runs with it by itself. In the source of QEMU 8.2:

```sh
cp tests/fixtures/os/i2c_pad.c QEMU/hw/i2c/
echo "system_ss.add(files('i2c_pad.c'))" >> QEMU/hw/i2c/meson.build
```

Then it needs a table that tells of the touchpad, and the description that it gives of itself:

```sh
iasl tests/fixtures/os/i2c_pad.asl
bin/omg tests/touchpad/description.omg pad.bin
qemu-system-x86_64 -M q35 ... -acpitable file=tests/fixtures/os/i2c_pad.aml \
    -device lpss-i2c,id=l0,addr=15.0,multifunction=on -device lpss-i2c,id=l1,addr=15.1 \
    -chardev socket,id=c,path=pad.sock,server=on,wait=off \
    -device i2c-hid-pad,bus=l1.0,address=0x15,chardev=c,rdesc=pad.bin,irq=10
```

In December 2026 this was run with Linux 6.8 and with OMG OS. The drivers of Linux take it for a touchpad and read it, and this program sends the same orders. The desktop of OMG OS was used with the touchpad alone, also from a stick and after a sleep. An imitation knows what its author knew: it cannot tell what a real one needs besides.

The first real one was the touchpad of an Asus X1500E. Its firmware gives the controller no place for its registers and leaves that to the system, which the imitation had foreseen. While a finger moves the touchpad sends a message every 7 ms, with one finger in each. Among the first 24 of each of two starts one step was twice as long; whether a message was lost there or never made is not known.

## What is not there

- Controllers that are not Intel's or AMD's DesignWare, touchpads on SMBus (some of Lenovo's and HP's), and those that speak a language of their own
- Touch screens, pens, and gestures with three fingers that move
- Pinching. What two fingers do is scrolling, up and down or to the sides, one of them at a time
- Waking the computer up with a touch
