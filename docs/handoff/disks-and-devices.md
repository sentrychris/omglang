# Handing over: disks, sticks, USB and the first try on a real PC

State on 2026-12-26. What is written elsewhere is only linked here. **Nobody has run OMG OS on a
real x86-64 PC.** All of it was tried in QEMU 8.2 without KVM, and where it says so on Linux 6.8.
Keep saying that until somebody has, and do not call any hardware supported.

## What is on main

| What | Read |
| ---- | ---- |
| Installer, its window, the layout of a disk, repair | [guide](../../tools/os/install/README.md), [ADR 9](../adr/0009-an-installed-disk.md) |
| Updates that can be undone, and their file format | [guide](../../tools/os/update/README.md), ADR 12 |
| Encrypted disks (LUKS2) | [guide](../../tools/os/crypt/README.md), ADR 15 |
| USB sticks in the desktop | [guide](../../tools/os/sticks/README.md), ADR 23 |
| Backups | [guide](../../tools/backup/README.md), ADR 28 |
| Beside Windows or Linux, the firmware's start menu | [guide](../../tools/os/firmware/README.md), ADR 29 |
| Disks of Windows and Linux (NTFS, BitLocker, ext4, btrfs, LUKS, LVM), reading only | [guide](../../tools/os/foreign/README.md), ADR 30 |
| FAT, exFAT, FUSE, SATA, NVMe, xHCI, HD Audio, disks with 4096-byte sectors | [tools/os](../../tools/os/README.md) |

## What comes with the pull request that has this page

- OMG OS from a stick, for a try on a real PC ([guide](../../tools/os/stick/README.md), ADR 38).
- USB on PCs from before xHCI: EHCI, OHCI, UHCI
  ([tools/os](../../tools/os/README.md#usb-controllers)).

Sound over USB, volume keys, and USB devices for programs (cameras, phones) come with the
kernel's pull request before it.

## What is finished and may not be on main

Branch `claude/project-thread-e5yw0n` is a store and must not be merged as it is: the parents of
its commits are the branches, and its `handover/` has scripts and translations that go with them.
Fetch it, then `git branch NAME COMMIT`.

| Branch | Commit | On top of | What it is |
| ------ | ------ | --------- | ---------- |
| `jpeg-eighth` | 126eb1013 | main | Large JPEGs at an eighth of their size. One commit, also given to the films |
| `usb-folders` | 29b1a3575 | network folders 1c6ae7e67 | `omg-folder open usb://1-6`: only the last commit counts, the one below it is tools/usb |
| desktop part | `handover/usb-desktop` | the same | Cameras and phones in the file manager: patches and the order to apply them |
| `usb-print-next` | 044eac61a | network folders, printing | Printers on USB without a driver (IPP over USB). Then run `handover/usb-print/system.py` |
| `scan` | 6a0c935c8 | `usb-print-next` | Scanning (eSCL) on the network and on USB, with a window |

Each has a README there with its commits, which of them to drop, and what was tested. They need
`tools/folders`, `tools/print`, help pages and `tools/lang` first. `handover/fill.py` puts the
translations back into the .po files when a rebase has shaken them.

## Making the stick's files

```sh
bin/omg tools/os/stick/build.omg omgos-stick
```

It makes `omgos-stick.zip` (copy its contents to a FAT32 stick) and
`omgos-stick.img` (write it to a whole stick, for example with Rufus). On the PC: Secure Boot
off, then choose the stick in the firmware's start menu. It never writes to the PC's disks. The
report is on the stick in `\REPORT\NNN\`. Reading one:

- Only `1-FIRMW.TXT`: the kernel never got as far as the stick. Look for `LAST-LOG.TXT` in the
  same folder after another start without switching off.
- `2-LOG.TXT` without `3-WORKS.TXT`: the desktop did not come up. The end of the log says where.
- `4-FOUND.TXT` lists the devices, and `not used` marks those without a driver.
- Options for `\OMGOS\OPTIONS.TXT`: `disks=off net=off sound=off cpus=1 selftest=none
  lines=screen trial=SECONDS`.

Nobody but the owner of a stick writes to it, and it is not a release: both were decided.

## What a real PC may show first

- Slow devices behind EHCI's translating hub (keyboards on Intel PCs from 2009 to about 2013):
  only tried with [an imitation](../../tests/os/usb_old.omg). If keys stay silent, begin there.
- xHCI on Intel PCs where the ports have to be switched over from EHCI (`xhci_route_ports`).
- Any real HD Audio codec. The search for a way through was checked with the descriptions of
  1,013 real ones, not with sound.
- Firmware that ignores `\EFI\BOOT\BOOTX64.EFI` on a fixed disk; x2APIC left on; ACPI tables with
  wrong checksums or above 4 GiB; 5-level page tables left on.
- No driver at all: touchpads on I2C, disks behind Intel RST/VMD or RAID, USB 3 hubs at their full
  speed, UASP, sound over HDMI, sound over USB on EHCI, OHCI and UHCI.

## Rules that are easy to break

- Never run the installer, `omg-update`, `omg-disk`, `omg-sticks` or `omg-start` against a real disk
  or firmware of the computer you develop on. Tests never name a real block device: take a file,
  `/dev/null`, a FIFO, a directory. `guest-writes.omg` and `ufwrite` only inside QEMU.
- Passwords and keys of disks are asked for each time, never stored, and never in arguments,
  logs or `/proc`.
- No key is in the repository (`*.key`); tests make their own. A key for signing updates and the
  job that uses it need the owner.
- Formats are fixed from the first release on: the record of the choosers (no update replaces
  them), `FORMAT 1` of backups, the layout of the start partition.
- The choosers exist twice and must agree: `build_chooser` in `build_os.omg`, `efi/chooser.omg`.
- FAT: the order of writing at the top of `fat.omg` keeps a disk whole. Every mistake in it was
  found by `tests/os/fat.sh` cutting the power, none by reading.
- A stick is a stranger's input: after a change to fs, fat, exfat or mount try a few thousand
  seeds of `tests/os/hostile.omg`.
- FUSE: a call may be made again after its question was answered, so it must have changed nothing
  when it fails with `P_ASKS`, and must not turn that error into another.
- USB drivers know only xHCI's rings. An older controller is made to look like one, so a change to
  how `usb.omg` uses rings has to hold in `usb_old.omg`; `tests/os/usb_old.omg` says so.
  What to look for there: a place in a ring that is used again while the controller may still read
  it, and packets that a hub or a half-done piece still holds when a transfer is stopped.
- Do not commit cryptsetup's test disks (GPL) or programs of Ubuntu that the checks by hand use.

## Traps in tests

- A disk started from UEFI in QEMU: give the variables a writable copy as pflash. With `-bios`
  OVMF writes a file NvVars to the first FAT volume it finds. A disk with `bootindex=` makes it
  forget BootNext.
- An older OMG OS that restarts under the firmware of Ubuntu 26.04 may not come back: switch the
  virtual machine off and on.
- `terminal=root` on the kernel's command line opens the kernel's terminal while init runs.
- `os-sticks`: never use `screendump` while it runs; it reads what windows say (`OMG_OUTLINE`).
- What is typed while a program in the foreground ends is lost: start it with `&` and wait for its
  end.
- `tests/os-boot.sh`: parts run side by side. `OMG_STICK_PARTS="writes stops"` picks parts of
  `os-stick`.
- cryptsetup, exfatprogs, dosfstools, mtools, sleuthkit and ntfs-3g judge our disks. Without them
  those checks are skipped.

## What comes next

1. A try on a real PC from the stick, and repairing what its report shows.
2. Touchpads on I2C (needs ACPI's methods to find them; QEMU cannot imitate the controller).
3. Sound over USB on the older controllers (transfers that keep time: `eh_open` and the others
   refuse kind 1), and interrupts for them instead of asking a hundred times a second.
4. USB 3 hubs, Intel VMD, updates from the network.
5. Left out on purpose: writing to NTFS and to disks of Linux, shrinking partitions of others,
   installing beside another system on an MBR disk.
