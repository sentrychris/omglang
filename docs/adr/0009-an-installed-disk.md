# 9. How a disk with OMG OS on it is divided

Accepted, December 2026.

## Context

The image that `build_os.omg` makes has an MBR with fixed places: the
kernel from sector 16, OMGFS from sector 2,048, a small FAT16 for UEFI.
That is fine for a stick and for tests. A disk that somebody installs on
is larger than 2 TiB one day, is seen by other systems, and has to stay
usable when the system is replaced by a newer one (backlog item I3).

## Decision

An installed disk has a GPT and three partitions:

1. **BIOS boot**, 8 MiB from sector 2,048: stage 2, and the kernel 15
   sectors after its beginning. It is twice as large as needed. A new
   kernel can go into the free half, and one write of one sector, stage 1,
   changes which half counts.
2. **EFI system**, 64 MiB, FAT32, with the loader and the kernel in one
   file, `\EFI\BOOT\BOOTX64.EFI`.
3. **OMGFS**, the rest, with a partition type of its own,
   `eda1483a-c765-4d17-a9d8-7f614e070f28`.

Stage 1 has the place of stage 2 in its bytes 432 to 439 and stage 2 the
rest relative to itself, so the image and the installed disk share both.
The loader tells the kernel which disk it came from by a GUID, the one of
the GPT or of the EFI partition, and the kernel takes the files on that
disk, not the first OMGFS that it finds.

The files a disk is made from, `/usr/lib/boot/bios.bin` and
`bootx64.efi`, are part of the system. So a running system can install
itself, without its own image.

Installing copies `/bin` and `/usr` and nothing else. The disk gets its
table and stage 1 last.

## Why not something else

- **The image copied to the disk, and OMGFS made larger.** Little work,
  but MBR ends at 2 TiB, there is no room for a second kernel, and two
  disks with the same image cannot be told apart.
- **The kernel as a file in OMGFS**, read by the loader. Then both
  loaders need a reader for OMGFS, and a kernel that cannot read its own
  file system cannot be started to repair it.
- **A boot program that others wrote** (GRUB, systemd-boot, Limine). The
  toolchain and the system are written in OMG, and ours exists.
- **A swap partition, or one for people's files.** OMG OS has no swap,
  and one OMGFS for everything never has the wrong size.

## Consequences

- A disk with fewer than about 110 MB is too small.
- 72 MiB are not for files, half of the first 8 for later.
- The type GUID and the numbers above are in `install/table.omg`,
  `install/engine.omg` and `kernel/mount.omg`, and a disk in the field
  keeps them: they can only be added to.
- Stage 1 is written over when another system puts its own boot program
  there. Starting with UEFI still works then.
- Some firmware wants an entry for a built-in disk. Making one means
  calling the firmware from the installer, which nothing does yet.
