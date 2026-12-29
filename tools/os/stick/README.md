# OMG OS from a stick, for a try

To find out how OMG OS gets on with a computer, without installing it: the whole system comes
from a USB stick into memory and runs there. It writes to nothing but the stick, and leaves a
report on it that Windows can read, also when it has crashed.

```sh
bin/omg tools/os/stick/build.omg omgos-stick
```

makes `omgos-stick.zip`, the files for a stick that has a FAT32 file system already, and
`omgos-stick.img`, a whole stick with one. [`readme.txt`](readme.txt) is on the stick too: it
is for whoever starts it, with the keys for the start menu, Secure Boot, and what is not
supported. The decisions are in [ADR 38](../../../docs/adr/0038-a-guest-from-a-stick.md).

It has started on [one real computer](../../../docs/handoff/disks-and-devices.md#the-first-laptop), and otherwise in QEMU only.

## What is on it

| | |
| --- | --- |
| `EFI\BOOT\BOOTX64.EFI` | the kernel and its loader, [`../efi/loader.omg`](../efi/loader.omg) with [`stick.omg`](../efi/stick.omg) |
| `OMGOS\SYSTEM.BIN` | the disk of the system, packed in pieces of 4 MiB ([`pack.omg`](pack.omg)) |
| `OMGOS\OPTIONS.TXT` | not there by itself: words for the [kernel's command line](../README.md#kernel-command-line), such as `idle=hlt` if the computer stands still now and then |
| `README.TXT` | for people |
| `REPORT\NNN\` | one folder for each try |

## How it starts

1. The loader takes the next free number, makes the folder and writes `1-FIRMW.TXT`: what the
   firmware says about the computer, its memory, its PCI devices, and which tables ACPI has
   (these are in `ACPI.BIN`, without those that hold a license key).
2. A log of the try before may still be in memory, if the computer was started again without
   having been switched off. It goes into the folder of that try, as `LAST-LOG.TXT`.
3. A menu: start; start with as little as possible (`cpus=1 disks=off net=off sound=off
   idle=hlt selftest=none`); or do not start. After 10 seconds it takes the first, or the second if the
   last try did not get as far as the desktop. After two of those in a row it does not start
   by itself.
4. `SYSTEM.BIN` is unpacked into memory, and each piece checked.
5. The kernel writes its lines [on the screen](../kernel/bootlines.omg) until the desktop
   takes it, so that a photograph shows where it stopped. If it stops, or stands still for
   four minutes, it starts the computer again.
6. A user `guest` without a password is logged in ([`../../login`](../../login/README.md)), and
   the window [First try](../../apps/tryout/README.md) opens.

## The report

`/bin/omg-report` ([`report.omg`](report.omg)) writes the rest, and what it has written is on
the stick a second later:

| | |
| --- | --- |
| `2-LOG.TXT` | the kernel's log |
| `3-WORKS.TXT` | only when the desktop came up |
| `4-FOUND.TXT` | what the system knows about the computer ([`found.omg`](found.omg)) |
| `5-ANSWERS.TXT` | what somebody said in the window. It is there as soon as the window is |
| `6-LIFE.TXT` | a line a minute, one about what the processor did in that minute (how warm, how fast, how much of the time asleep, how many watts, and what the battery gives), and one for each thing that comes, goes or changes |
| `LOGS\` | what the services said |

There are no serial numbers in it, no license keys, no names of volumes or files on the
computer's disks or of wireless networks, and only the maker's half of the address of a network
card. It does have the names of the computer and its parts, the sizes of its disks, and the
addresses that the network gave it.

## What it does not write to

The kernel decides, in one place: [`../kernel/guest.omg`](../kernel/guest.omg).

| | |
| --- | --- |
| disks inside the computer | every write is refused where all disks pass (`disk_io`), and once more in the drivers for IDE, SATA, NVMe and virtio |
| other sticks and USB disks | the same; only the volume that the firmware read the loader from takes writes, and nothing around it |
| their registers | `/dev/mem`, `/dev/port` and `/sys/bus/pci/devices/*/config` take no writes for what drives a disk |
| USB disks past their driver | `/dev/bus/usb` does not give them away |
| the firmware's variables, the clock on the mainboard | are left alone |

A program with all rights can still write to the registers of other devices. The firmware's own
methods for battery, lid and sleep need that ([`../../power`](../../power/README.md)).

## Tests

- `tests/run.sh os-stick`: in QEMU. A program with all rights tries every way to write, on two
  machines with five other disks, which have to be the same byte for byte; a kernel that
  stops; a firmware that leaves switched on what it can; a stick that was copied badly; and
  the whole system with its desktop.
- `tests/run.sh tryout`: the window.
- In parts: `OMG_STICK_PARTS="writes stops" tests/run.sh os-stick`.
