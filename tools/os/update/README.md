# Updates

`omg-update` puts a new OMG OS beside the one that is running. The new one is started once and has to prove itself. If it does not, because it does not start, crashes, or the power went while it was copied, the old one comes back by itself. The reasons for how that is done are in [decision 12](../../../docs/adr/0012-updates-that-can-be-undone.md).

It has been tested in QEMU only, not on a real computer. There are no official updates yet: nobody keeps a key for them.

## On a computer with OMG OS

It needs an [installed](../install/README.md) system. One that runs from a stick or an image has no room for a second one.

In the desktop, open the file in the file manager, or "Updates" in the launcher. That is a page of the [settings](../../apps/settings/README.md), which asks `omg-update --talk`. In a terminal:

```
$ admin omg-update new.update
OMG OS 2026-12-25 14:30, made 2026-12-25, signed by mine
Reading 10% 20% ... 100%
Removing
Copying 10% 20% ... 100%
Checking 10% 20% ... 100%
Done.
It is tried at the next start. If it does not prove itself, this one comes back.
```

Restart whenever it suits. Files in `/home` and `/etc` are the same for both systems.

| Command | What it does |
| ------- | ------------ |
| `omg-update` | Shows both systems, which one starts by itself, and whether one did not prove itself |
| `omg-update FILE` | Installs the update in the file |
| `omg-update --check FILE` | Only says what is in it and who signed it. Works on any system |
| `omg-update --back` | Has the other system tried at the next start |
| `omg-update --works` | Keeps the system that is running, without waiting for the proof |

`--older` allows an update that is older than the running system, and `--wait SECONDS` changes how long a new system has to prove itself (300 without it, at least 60).

**To choose by hand** which system starts, hold a key, the space bar for example, while the computer starts: a menu shows both, and 1 or 2 starts one of them this once.

```
Press 1 or 2 to start this system once:
  1  OMG OS 2026-12-25 14:30
  2  OMG OS 2026-12-29 10:05, starts by itself
```

A system is named after the day and the time (UTC) at which it was made. The menu belongs to the disk and not to the system, and only a repair replaces it: a disk that was installed before 2026-12-29 does not say which one starts by itself until then.

**A system proves itself** when every service that came with it (`/usr/lib/services`) has run for 20 seconds, or has ended as it should. The service `update` looks at that, once a second. The desktop only counts as running while somebody can use it: the login screen, or the desktop of whoever is logged in, has been there for five seconds without ending (`/run/login/up`). A service that you added yourself in `/etc/services` does not count: it may have been broken before.

**If neither system starts**, start from a stick with OMG OS and choose "Repair the system on it" in the installer, or type `admin omg-install --repair`. It keeps the files of the disk, see [the installer](../install/README.md#repairing).

**On an encrypted disk** nothing is different: the password is the same for both systems. The program that asks for it comes with each of them, and an update that has none is refused.

## Making an update

```sh
bin/omg --build tools/os/build_update.omg build_update
./build_update --new-key mine               # once: mine.key and mine.pub
bin/omg tools/os/build_system.omg omgos     # the system, with its date
./build_update --key mine.key omgos.img new.update
```

Whoever has `mine.key` can make updates that a computer with `mine.pub` in `/etc/update-keys` installs. Keep the first one secret, and put the second one there as root.

## The file

| Bytes | What it is |
| ----- | ---------- |
| 16 | `OMG OS UPDATE 1` and a line feed |
| 4 | The length of the list, low byte first |
| that many | The list, JSON: `{name, when, key, files}`. A file is `{path, size, mode, sha256, packed}`, a link `{path, link}` |
| 64 | The signature of all of the above: ECDSA, P-256, SHA-256, `r` and `s` |
| the rest | The files in the order of the list, each compressed with gzip into `packed` bytes |

Only paths in `/bin` and `/usr` can be in it. The signature is checked before anything in the list is believed, and the SHA-256 of every file before the first change to the disk, again while copying, and once more from the disk.

A key is one line of text, `omg-os-update-key NAME p256 HEX`. The numbers that a signature needs are derived from the key and the text ([RFC 6979](https://www.rfc-editor.org/rfc/rfc6979)), not drawn at random, so a poor random generator cannot give the key away.

## The first partition

In sectors from its beginning, which is at sector 2,048 of the disk:

| Sector | What it is |
| ------ | ---------- |
| 0 | The program that chooses, for a BIOS: `build_chooser` in [`build_os.omg`](../build_os.omg). The one for UEFI is [`efi/chooser.omg`](../efi/chooser.omg), in the EFI partition |
| 16, 32 | Two copies of the record |
| 16,384 | Slot 1: stage 2 and the kernel for a BIOS, and 4,096 sectors further the file for UEFI, and 8,192 sectors further what [asks for the password](../crypt/README.md) of an encrypted disk |
| 32,768 | Slot 2, the same |

The record is 512 bytes: `OMGSLOTS`, a version, a serial number (the higher one counts), which slot works, which is to be tried, whether that has been done, which one failed, the seconds for a trial, a name for each slot, and a CRC-32 at the end. [`slots.omg`](slots.omg) has the exact places.

What happens at the start:

| The record says | What is started |
| --------------- | --------------- |
| nothing is to be tried | the one that works |
| one is to be tried | that one, after writing down that it was. If that cannot be written, the one that works |
| one was tried, and never said that it works | the one that works, after writing down that the other one failed |
| nothing, both copies are damaged | slot 1 |

A slot that is empty or cannot be read makes room for the other one.

## The parts

| File | What it does |
| ---- | ------------ |
| `update.omg` | The command |
| `talk.omg` | `omg-update --talk`, for the settings: requests and answers as lines of JSON |
| `machine.omg` | This computer: which system is running, where the disk has both, the keys it trusts |
| `apply.omg` | Installs, keeps, goes back. Asks nothing and prints nothing |
| `slots.omg` | The first partition: the record and the slots |
| `pack.omg` | Update files: makes and reads them |
| `keys.omg` | Keys and signatures |
| `release.omg` | `/usr/lib/os-release`: what a system is called and when it was made |
| [`../kernel/trial.omg`](../kernel/trial.omg) | The countdown, and `/dev/watchdog` |

`tests/run.sh os` lets every single write to the first partition fail, or get lost, and cuts the power at every step. `tests/run.sh os-boot` starts real updates in QEMU: a good one, one whose kernel cannot run, one that panics, one whose service crashes, and one that is cut off.

Other programs find what they may want to show in `/run/omg-update.json`, which everybody can read: `{running, works, trying, failed, news, names}`. The desktop reads it and says so when an update worked, or did not.

## Left out

- Getting updates from the network, and telling people that there is one.
- Updates that only have what changed. A whole system is about 45 MB.
- A hanging kernel with interrupts turned off is not noticed, because the countdown needs the timer. The reset button gets the old system back.
