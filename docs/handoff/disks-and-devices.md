# Handing over: disks, sticks, USB and the first try on a real PC

State on 2026-12-26, with [the first laptop](#the-first-laptop) added a day later, and disks of other
systems and checking disks as of 2026-12-29. What is written
elsewhere is only linked here. **One real x86-64 PC has run OMG OS, from a stick.** All else was tried
in QEMU 8.2 without KVM, and where it says so on Linux 6.8. Say so, and do not call any hardware
supported.

## What is on main

| What | Read |
| ---- | ---- |
| Installer, its window, the layout of a disk, repair | [guide](../../tools/os/install/README.md), [ADR 9](../adr/0009-an-installed-disk.md) |
| Updates that can be undone, and their file format | [guide](../../tools/os/update/README.md), ADR 12 |
| Encrypted disks (LUKS2) | [guide](../../tools/os/crypt/README.md), ADR 15 |
| USB sticks in the desktop | [guide](../../tools/os/sticks/README.md), ADR 23 |
| Backups | [guide](../../tools/backup/README.md), ADR 28 |
| Beside Windows or Linux, the firmware's start menu | [guide](../../tools/os/firmware/README.md), ADR 29 |
| Disks of Windows, Linux and Macs (NTFS, BitLocker, ext4, btrfs, XFS, LUKS, LVM, APFS, HFS+), and writing to NTFS and ext4 | [guide](../../tools/os/foreign/README.md), ADR 30, ADR 48, ADR 52 |
| FAT, exFAT, FUSE, SATA, NVMe, xHCI, HD Audio, disks with 4096-byte sectors | [tools/os](../../tools/os/README.md) |

Also there, or in the pull requests that are open on 2026-12-26:

| What | Read |
| ---- | ---- |
| OMG OS from a stick, for a try on a real PC | [guide](../../tools/os/stick/README.md), ADR 38 |
| USB on PCs from before xHCI: EHCI, OHCI, UHCI | [tools/os](../../tools/os/README.md#usb-controllers) |
| Sound over USB, volume keys, `/dev/bus/usb` | [tools/os](../../tools/os/README.md) |
| Recording, with HD Audio and on USB | [tools/os](../../tools/os/README.md#programs) |
| Files of cameras (PTP) and phones (MTP), also in the file manager | [tools/usb](../../tools/usb/README.md), [folders](../../tools/folders/README.md), [file manager](../../tools/apps/files/README.md) |
| Webcams: photos, the window "Camera" | [tools/camera](../../tools/camera/README.md) |
| Printers on USB without a driver (IPP over USB) | [tools/print](../../tools/print/README.md) |
| Scanning on the network and on USB (eSCL), passwords, copies; certificates that printers and scanners sign themselves | [tools/scan](../../tools/scan/README.md) |

No camera, phone, printer or scanner was ever near the last four. The imitated ones behave oddly in
the ways that libmtp, libgphoto2, ipp-usb and sane-airscan make allowances for. When a real one
does something new, teach it to the imitation first: `tests/fixtures/os/usb_media.omg` and
`usb_printer.omg`, `usb_webcam.omg`, `tests/print/printer.omg`, `tests/scan/scanner.omg`.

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
- Options for `\OMGOS\OPTIONS.TXT`: `disks=off net=off sound=off cpus=1 idle=hlt selftest=none
  lines=screen trial=SECONDS`.

Nobody but the owner of a stick writes to it, and it is not a release: both were decided.

## The first laptop

An Asus X1500E (X1500EA) with a Core i5-1135G7, on 27 December 2026, started from a stick by its UEFI
with Secure Boot off. What its owner said in the window "First try", and what the report shows:

| Part | On this laptop |
| ---- | -------------- |
| Start | The first try did not get to the desktop: [K57](../../CHANGELOG.md) lists the five repairs. Now it is there after 6 seconds, logged in |
| Processor, memory | 8 of 8 cores, 15 GiB. The old 8254 timer counts wrongly and is not used |
| Screen | 1920 x 1080, as the firmware set it. The graphics card's own speed is not used |
| Keyboard | Works |
| Touchpad | ELAN1200 (04F3:309F) on Intel's I2C controller 00:15.1: moving, clicks left and right, dragging, and scrolling with two fingers. The firmware had given the controller no place in memory, so the driver chose one |
| Wi-Fi | Intel Wireless-AC 9461 (kind 351): joined a phone's hotspot (2.4 GHz) and a building's network (5 GHz, channel 52), both with WPA2. The speed was not measured |
| Clock | 360 days slow after the start, right once the network was there |
| Sound | Left and right heard, codec 10EC0897 |
| Battery, cable | Read, and followed for 18 minutes. It lost 6% in 8 minutes in which nothing much ran. What was written against that ([K48](kernel.md#how-deeply-the-processor-sleeps-k48)) has not run there yet |
| USB | The stick. The camera (322E:2103, USB 2.0, one of those that need no driver of their own) was seen before there was [a driver](../../tools/camera/README.md) for such cameras, which has not been tried there yet. The same goes for Bluetooth (8087:0AAA, 12 Mbit/s), see [below](#bluetooth) |
| Disk | An NVMe disk (Intel SSDPEKNU512GZ) and its partitions are read. From the stick of the first tries nothing is written to it. It is what the system was installed on, see below |
| Switching off | Works. Sleep and the lid were not tried |

**Installed** on the evening of the same day, from commit `85700d69`. Its owner says that it works
perfectly: films, games in the emulator, the other programs, and the web in the browser. No
report was made of the installed system. So nobody has looked at its logs yet, or at how it does over
weeks, after an update, or when the battery runs empty while it writes.

## What a real PC may show first

- Slow devices behind EHCI's translating hub (keyboards on Intel PCs from 2009 to about 2013):
  only tried with [an imitation](../../tests/os/usb_old.omg). If keys stay silent, begin there.
- xHCI on Intel PCs where the ports have to be switched over from EHCI (`xhci_route_ports`).
- Other HD Audio codecs than the one above. The search for a way through was checked with the descriptions of
  1,013 real ones, not with sound.
- Sockets and microphones of HD Audio, on any computer. If the loudspeakers stay silent with nothing
  plugged in, `sound=all` on the kernel's command line has them play, and the lines after `Codec` in the
  log say what the board claims about its sockets.
- Firmware that ignores `\EFI\BOOT\BOOTX64.EFI` on a fixed disk; x2APIC left on; ACPI tables with
  wrong checksums or above 4 GiB; 5-level page tables left on.
- Touchpads on I2C other than the one above: only tried with
  [imitated ones](../../tools/touchpad/README.md#trying-it).
  `LOGS\TOUCHPAD.TXT` in the report has the description and the first messages of a real one.
- Disks behind Intel's VMD, which many laptops with an Intel processor of the 11th generation or
  later have switched on: only tried with
  [an imitation](../../tools/os/README.md#disks-behind-intels-vmd). The log says `Intel VMD at` and
  how many devices are behind it. If a computer stops there, `disks=off` gets past it.
- Hubs of USB 3: their fast half has only been tried with
  [an imitation](../../tools/os/README.md#hubs-of-usb-3). What does not work there goes on at the
  speed of USB 2, and the log says so.
- Disks on USB that take several commands at a time (UASP): only tried with
  [QEMU's and imitated ones](../../tools/os/README.md#fast-usb-disks). One that gets into trouble goes
  on the older way, and the log says `goes on without UASP`.
- Webcams: only tried with [imitated ones](../../tests/camera/README.md). `camera show` says what
  one can do. Cameras that are not on USB (Intel's IPU6) have no driver. The desktop's sign for a
  camera in use does not say which program has it: the shell sees only the processes of its own user.
- Sound, microphones and webcams on EHCI, OHCI and UHCI: tried in QEMU with imitated devices, and
  behind a translating hub only with the imitation above. If sound has gaps there, begin with the
  times in `ei_hub_has_time` and the eighths in `ei_split_mask`.
- No driver at all: volumes of a RAID, sound over HDMI.

## Bluetooth

Keyboards, mice and headphones ([guide](../../tools/bluetooth/README.md), [ADR 68](../adr/0068-bluetooth-in-two-programs.md)), written on
29 December 2026. **No real adapter and no real device was ever near it.** The other side was Google's Bumble,
and what we imitate ourselves ([how](../../tests/bluetooth/README.md)). What a real one may show first:

- Intel's chip in the first laptop has to take 675 kB of a program before it does anything. That was
  written after FreeBSD's driver and tried with a chip that compares each byte. If it fails, the log of the
  service says after which step (`admin service log bluetooth`), and `omg-bluetooth` in one line why.
- Adapters differ in which orders they know. What one does not know is done
  without, and the log says so once (`the adapter does not do 0c56 (1)`: the number of the order, and that of the error).
- An adapter shares its antenna with Wi-Fi. Nobody has looked at how the two get along.
- Classic keyboards that want to call the computer: which side proves first who it is differs, and adapters
  give errors when both begin (`CLASHES`).
- A device that is there and is called, and nothing comes of it: it is called again after a pause that gets longer, up to
  8 s, or a minute when it did not know our key. `omg-bluetooth connect NAME` ends the pause.

- Headphones: the sound was only ever decoded by FFmpeg and by a decoder of ours, and nobody has listened to it. If it stutters,
  the log says `the radio was too slow for N pieces of the sound`; if it does not, the times in
  [`stream.omg`](../../tools/bluetooth/lib/stream.omg) are the place to look (`CROWD`, `JAM`, `BEHIND`).
- Films with headphones that do not say how late they are: 150 ms is a guess (`LATE` in the service).
- Headphones that send CLOSE, as some may do that switch between a telephone and a computer, lose the whole connection, and
  nobody calls them again until somebody says `omg-bluetooth connect NAME` or they call. It would be better to wait for them.
- The sound server has them through [`far.omg`](../../tools/desktop/sound/far.omg). `volume cards` lists them as `bluetooth-NAME`.

Next: microphones of headsets, which are another profile (HFP) and other packets (SCO, on isochronous endpoints of
the adapter, which `omg-usb-talk` does not use yet). After that perhaps the battery of a mouse in the bar, and the file for
adapters of Realtek, which many sticks have.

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
- The names in `listed_all()` can have a mark in front of the slash, also a letter. Lists without
  such marks are read with `word_next`, never with `listed_next`.
- Do not commit cryptsetup's test disks (GPL) or programs of Ubuntu that the checks by hand use.

- Cameras and phones: never believe the number of a file after an error or after a card was changed.
  Phones without Android's additions take a file only as a whole, when it is closed, so an
  original may go only after `close` has said yes. A folder with something in it that the device
  does not describe is not empty.
- On unplug, the kernel can drop a FUSE mount between the watcher's read of
  `/proc/mounts` and `umount`. After a failed unmount, look again for a folder
  of **any** user before taking the empty directory away. The `folders` suite
  forces this order of events. `OS_BOOT=phones tests/run.sh os-boot` tries it in QEMU.
- The `lively` test phone takes a picture and later removes it. Keep its
  number for both events. A file copied to the phone in between can have
  the newest number, as in the 20 MB transfer in `tests/folders/mounted.sh`.
  [The fixture test](../../tests/usb/lively.omg) forces that order without a timer.
- Printers say no with HTTP 200, and scanners with 409, which means busy or no paper: ask for the
  state. One cable has a few lanes, and nobody can hang up on it (`tools/print/usb/lane.omg`).

## A damaged tree at startup

K54 is solved. On 2026-12-27 [one QEMU run on `3acc266d`](https://github.com/sentrychris/omglang/actions/runs/52039075096/job/160903314135)
reported keys outside the range of a tree block nine times before init failed to open
`/etc/group.new`.

**The cause.** All volumes share one way through a tree (`tree_way`), and the filesystem's lock
keeps apart those who go it. `shm_init`, which makes `/dev/shm` while the kernel starts, did not
take the lock. At that moment the firewall's task has just begun and looks for its rules on the
disk. When the two met, `/dev/shm`'s first item was put into a block of the disk's tree, and the
block above did not know of the change. Then either the kernel found keys that do not belong
there, or nothing was said and later changes to that block never got to the disk.

**How it was proven.** The kernel was given pauses at that place. The firewall's task was held
after its K-th lookup, for K from 1 to 12. For K = 2 to 8 and 10 the disk was damaged, and for 2
to 7 of these without any warning: `image.omg check` found 8 problems afterwards. With other names
on the disk, one of 12 runs gave the warning of the guest on GitHub, with the same words. With
the lock and the same pauses the disk stays whole.

**Who may have it.** Only a computer with a network card that the kernel itself knew when it
started, because the firewall's task begins at the start only there. A card that a program drives
(Wi-Fi) comes later. That is from reading the code. What the two tasks do must also meet within
microseconds, and it was seen once in all runs on GitHub. A disk that was damaged like that stays
so. The kernel says at the next start "Something on this disk was damaged" if it noticed, and
"Repair the system on it" in the installer refuses such a disk. `admin fsck` says what is wrong,
and `admin fsck --mend` repairs it ([next section](#checking-and-repairing-a-disk-k58)).

**What looks for such faults now:**

- What begins to use a tree asks `fs_is_mine()`. Without the lock the kernel says "BUG: a
  filesystem is used without its lock", with the callers. All suites that start OMG OS fail when
  a log has such a line. The kernel from before said it at every start.
- What changes a block looks whether the block above knows of the change (`node_own`). Before a
  block is written, its keys are looked at (`node_in_order`). If something is wrong, the disk
  keeps the state of its last commit and takes nothing more. In the old kernel this saves the
  disk in most cases, not in all: one that has looked up the wrong thing writes a sound tree with
  the wrong contents.
- Both ways into a leaf check its first and last keys against every block above it. Before, a
  seek in the gap between two leaves could return an earlier key when a separator was wrong.
  [The tree tests](../../tests/os/tree.omg) have all of these.

On the first range error outside the self-test, find the lines starting with `[FS] Tree` in the
serial log. `descent` means a lookup from the root. `after` gives the last key of the previous
leaf. Read down from the root, matching each child number to the next block and its header.
Compare the owner, commit and changed flags, then check the leaf against every `low` (inclusive)
and `high` (exclusive). A key is shown as file number/place. Items of another volume there mean
that somebody had no lock.

The [file tests](../../tests/os/files.omg) also cover the first pass over files left without names
after a restart. If its first read failed, cleanup could stop with blocks still allocated. If the
entry could not be loaded for lack of memory, cleanup could erase it without checking it. Both now
return the error and keep the marker, and the disk's task tries again on another turn. After four
failed reads it leaves the marker for a remount or the next request for deferred cleanup. Running
out of memory does not use up those retries.

## Checking and repairing a disk (K58)

[The guide](../../tools/os/check/README.md) says what `fsck` does, and
[decision 59](../adr/0059-checking-a-disk-in-use.md) why it is made like that. For whoever changes it:

- `held.omg` keeps one state of a volume. `free_done` puts blocks that become free into `freed`
  while somebody holds it. Blocks that take turns are copied: the state and the descriptors at
  once, the bits of a group when they change for the second time. A new kind of block that is written over in
  place has to be added there.
- `fs_reopen` goes on from the newest state on the disk after `remount,rw`. Open files stay open,
  also those without a name. What was in memory only and could not be written is lost, and
  `fsync` says so.
- The mark "should be checked" is kept when something damaged was met after the state was held:
  "whole" is refused with `EIO` then, and `fsck` says to check again.
- `rescue.omg` must never trust a number from the disk before it has compared it: sizes up to
  2^44, blocks inside of the volume, names without `/`. The random test makes checksums that are right
  around wrong contents for that.
- `is_whole` of `rescue.omg` and the strict check in `omgfs.omg` have to agree. The random test
  asserts it for every disk. If you change the format, change both.

The desktop says that a disk should be checked (`shell/damage.omg`, from `/proc/fs/omgfs`). Damage in
the blocks that say what is free counts as "check", although nothing can be written then: only
`V_READONLY` with `RO_BROKEN` or `RO_LEFT` is "refuses".

Not done (K63):

- The installer's repair could do it by itself.
- When a disk takes no writes from the very start (its newest state is damaged, and only the one
  before can be read: `hurt.omg` with `mark newest`), nobody can log in, and `poweroff` does not work either: `init` cannot make its socket in `/run`.
  The way that is prepared: in `main` of `tools/init/init.omg`, with `--boot`, try to make a
  file in `/run`. If that fails, mount small directories in memory on `/run` (mode 755), `/tmp` (1777)
  and what else has to be written, before anything else starts. The kernel has `mount -t tmpfs` for it.
  Give them a small `size=`: without it each may take half of the memory. Then the machine
  `newest` in `tests/os-check.sh` can be switched off with `poweroff` in place of `/proc/sysrq-trigger`.

Directories in memory (`memfs.omg`) are volumes like those on the disk. The limit is a number, `Store.most`,
and their blocks are as many as the computer has pages and some more, so a full one can still be written
to where there is something (`fs_room_again`). `tests/fixtures/os/utmpfs.omg` prints the same on Linux 6.18.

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
- `chkdsk` says little on the screen. All that it has corrected is in a file on the disk itself:
  `tests/foreign/ntfs_test.omg chkdsk IMAGE` shows it. Copy a disk before `chkdsk /f`, or what was
  wrong is gone. A disk for Windows is a `.vhd` that `diskpart` attaches (`tests/foreign/windows.ps1`).
- Windows packs files as its own programs (`compact /exe`) only where its filter "Wof" looks at the disk. On a
  Windows Server that is `C:` alone until `fltmc attach Wof X:`, elsewhere `compact` does nothing, and says so
  only on the screen. Where the filter is missing such files are zeros. `ntfs_test ways DISK` counts them.
- Random changes of a disk do not find what somebody can do who means harm: such a disk has sums that are
  right and trees that lead to themselves. `tests/foreign/harm_apfs.py` and `harm_hfs.py` make some.
  Whoever reads another tree or packed data should add theirs there.
- What `compression_encode_buffer` of macOS packs as zlib (`tests/foreign/mac_pack.c`) has no sum at its end, and
  macOS reads it. So nothing behind it is no damage, but a sum that is there has to be right.
- The windows of the kernel's own terminal cannot wait for a program: `mkdir` and `cd` there do
  not work in a directory that `omg-mount` looks after. Tests need a program for that.
- A disk that the kernel at hand cannot read, such as the older XFS: unpack Ubuntu's packages
  `linux-image` and `linux-modules`, start that kernel in QEMU with its modules `9p` and `xfs`, mount
  the files of the computer over 9p, and run `tests/foreign/make.sh xfs-old` in a chroot there.
- Disks of Macs are made by macOS on GitHub: a temporary branch with a workflow that runs
  `tests/foreign/mac.sh` and keeps what it has made (such machines are few, so ask who else needs one). There
  `sudo` asks nothing. Images are attached with
  `hdiutil attach -nomount -imagekey diskimage-class=CRawDiskImage`. macOS 15 cannot make Core Storage
  any more. Only Time Machine can make snapshots, and it is switched off there:
  `tests/foreign/mac_time.sh` switches it on. [`core.omg`](../../tests/foreign/core.omg) puts a Core Storage around any other disk, whole or damaged.
- cryptsetup, exfatprogs, dosfstools, mtools, sleuthkit and ntfs-3g judge our disks. Without them
  those checks are skipped.

## What comes next

1. A report from the first installed laptop after some weeks, sleep and an update there, and tries
   from the stick on other PCs.
2. Touchpads of other makers. Scrolling to the sides and the page in the settings are written and
   were tried with imitated touchpads only: ask how they do on the first laptop.
3. Interrupts for the older USB controllers, instead of asking a hundred times a second.
4. Updates from the network. A real VMD: the first laptop has one, switched off in
   its settings. A [stick for a try](../../tools/os/stick/README.md) writes nothing to the disks, so it
   can say what the driver finds there with VMD switched on.
5. Old printers and scanners that need a driver, and printers that want a password (D7). A job
   waits in the background, where nobody can be asked, so the second needs a place for passwords
   first. Scanners ask each time.
6. A disk with NTFS that somebody works with, changed by us and then checked by Windows. Until
   that was done with some, nobody gets it without "Allow changes...".
7. Writing to btrfs and XFS (K40). Nothing of it is begun. `tools/os/foreign/ext4_write.omg` and its
   journal show how changes are kept together there; btrfs needs its own: new blocks for each change, all
   copies and checksums, and a new superblock last. `tests/foreign/changes.omg` makes random changes
   for any filesystem, `ext4_test.omg crash` shows how to try power cuts, and the kernel of the
   containers has btrfs to compare with.
8. Left out on purpose: shrinking partitions of others, installing beside another system on an MBR
   disk, writing to disks of Macs.
