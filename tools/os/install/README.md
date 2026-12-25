# The installer

`omg-install` puts OMG OS on a disk of the computer it runs on, or into an image file. After that the disk starts by itself, from a BIOS and from UEFI.

It has been tested in QEMU only, not on a real computer. Try it on one whose disk may be lost.

## On OMG OS

Start a computer from a stick or an image with OMG OS on it, open the terminal and type `admin omg-install`. That asks for the password of whoever is logged in, because only root may write to disks. It shows every disk with its size, its name and what is on it, and asks five things: which disk, what the computer is called, where it is, whether the files shall be [encrypted](../crypt/README.md), and at last to type `erase sdb` (or whatever the disk is called).

```
  1  sda, 20 MB, QEMU HARDDISK
       cannot be chosen: this system is running from it
       partition 1, 15 MB: files of OMG OS
       partition 2, 4 MB: FAT16 (OMG-OS), for UEFI

  2  sdb, 314 MB, QEMU HARDDISK
       looks empty

Which one is for OMG OS? Its number, or nothing to stop.
> 2
```

A stick that was plugged in while the system runs is in use, because its files are in `/media`. `umount` it first. The disk needs room for the system twice, because an [update](../update/README.md) goes beside it, and about 150 MB more. `--name`, `--zone`, `--password` with `--keyboard`, and `--plain` answer the others in advance. Nothing answers the last one: there is no option that erases a disk without asking. The program `Install OMG OS` in the desktop asks the same in a [window](../../apps/installer/README.md). `--list` shows the disks and ends.

What is copied is `/bin` and `/usr`, the directories that are the system's, and all of it belongs to root. Files that people made stay where they are, so do the example programs of the small image. `/etc/hostname`, `/etc/timezone` and `/etc/localtime` keep the answers. There is no question about people: a system that was just installed asks who uses it when it starts for the first time.

## Repairing

"Repair the system on it" in the [installer's window](../../apps/installer/README.md), or `admin omg-install --repair`, on a computer that was started from a stick, makes a disk with OMG OS start again. The command shows the disks, asks which one, and at last to type `repair sdb`. Then it puts the system of the stick on that disk, beside the one that is there, and writes again whatever is missing or damaged of the partition tables and the programs that start a disk. Everything in `/home` and `/etc` stays. For a disk with encrypted files it asks for the password first, and they stay encrypted.

It refuses a disk whose files are damaged, because a repair would write to them, and one that something else has been put on since: other partitions, or another filesystem over its beginning. It cannot bring back files. The EFI partition is made anew unless it is exactly as the installer left it, so files that somebody else put there are lost.

## On Linux, macOS and Windows

There it makes an image, for a virtual machine or to be written to a disk later:

```sh
bin/omg --build tools/os/install/install.omg omg-install
./omg-install --from omgos.img --image disk.img --size 4G
```

With `--password FILE` the files in it are encrypted, with the first line of FILE for a password, which is typed on an American keyboard unless `--keyboard` names another one. The file takes up only what is in it, not all of its size. A file that is there already is only written to after `erase disk.img`, and never when it is the one that is installed from.

## What keeps other disks safe

- On any system but OMG OS it writes to ordinary files and refuses everything else: disks, partitions, other devices, pipes, directories, and links that lead to one of these. There is no option to change that.
- On OMG OS only root can write to disks, and the kernel refuses to write to one with something on it that is in use (`EBUSY`, see [blockdev.omg](../kernel/blockdev.omg)). It asks that for every write, not only when the disk is opened.
- The program holds on to the disk that it showed. If it is pulled out before the last answer and another one gets its name, writing fails, and nothing is written to the other one.
- A disk that cannot be read is called that, and not `empty`, and cannot be chosen.
- Only the exact words count. `yes`, an empty line and the end of the input stop it, and until then nothing has been written.
- The old partition table is removed first, and the new one written last, after everything has been read back and compared. If the power fails in between, no computer starts from half a system. `tests/fixtures/os/install-rules.omg` lets every single write fail, and loses it, to see that both are noticed.

What cannot be undone is the last answer itself. The size, the name and the contents that it shows come from the disk, and a file system that it does not know is called `something unknown`, not `empty`.

## How the disk is divided

The reasons are in [decision 9](../../../docs/adr/0009-an-installed-disk.md), and those for two systems in [decision 12](../../../docs/adr/0012-updates-that-can-be-undone.md).

| First sector | Size | What it is |
| ------------ | ---- | ---------- |
| 0 | 1 MiB | Stage 1 for a BIOS, then the GPT |
| 2,048 | 32 MiB | "BIOS boot": what chooses one of two systems, and the kernels of both ([how it is divided](../update/README.md#the-first-partition)) |
| 67,584 | 64 MiB | "EFI system": FAT32 with `\EFI\BOOT\BOOTX64.EFI`, which chooses too |
| 198,656 | the rest, at most 55 TiB | OMGFS, type `eda1483a-c765-4d17-a9d8-7f614e070f28` |
| the last 33 | | The copy of the GPT |

With [encryption](../crypt/README.md) the third partition begins with 16 MiB for the passwords, and the OMGFS, encrypted, is behind them. Its type stays the same.

The system is in `/system/1`, the next one will be in `/system/2`, and `/bin` and `/usr` are links to `/system/now/bin` and `/system/now/usr`: `now` is whichever was started.

Stage 1 has the first sector of what it loads in its bytes 432 to 439. The kernel learns from the loader which disk that was, by the GPT's GUID (BIOS) or the partition's (UEFI), and takes the OMGFS on the same disk.

## The parts

| File | What it does |
| ---- | ------------ |
| `install.omg` | The questions, as text |
| `talk.omg` | The same questions, asked by another program: the [window](../../apps/installer/README.md) |
| `choices.omg` | The disks for both, and why one cannot be chosen |
| `engine.omg` | Puts a system on a disk. Asks nothing and prints nothing, so that a program with windows can use it too |
| `targets.omg` | The disks and image files that can be written to. Nothing else opens one |
| `look.omg` | What is on a disk |
| `table.omg` | Partition tables: reads MBR and GPT, makes GPT |
| `fat32.omg` | Makes the FAT32 partition |

`tests/run.sh os` tests the Linux side, and `tests/run.sh os-boot` installs onto an empty disk in QEMU and starts from that disk alone.

## Left out

- Keeping what is on a disk: it always takes all of it. Installing beside another system, into a free partition, does not work.
- Firmware that starts a built-in disk only when it has an entry of its own: none is made. `\EFI\BOOT\BOOTX64.EFI` is what firmware looks for without one, and by the UEFI specification that is meant for disks that can be taken out. Most PCs do it for built-in ones too, and those that do not need the entry to be made in their setup program.
- A second IDE disk: the kernel's IDE driver knows only the first one. SATA, NVMe and USB disks are all seen.
- Encrypting a disk that has files on it already.
- Secure Boot, RAID, disks with sectors that are not 512 bytes.
