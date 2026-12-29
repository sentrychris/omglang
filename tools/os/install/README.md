# The installer

`omg-install` puts OMG OS on a disk of the computer it runs on, or into an image file. After that the disk starts by itself, from a BIOS and from UEFI.

It is tested in QEMU, and was used on one real computer, [a laptop](../../../docs/handoff/disks-and-devices.md#the-first-laptop). Try it on one whose disk may be lost.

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

On a disk that has something else on it there is one more question: whether OMG OS shall use its free space, or erase it. See [beside another system](#beside-another-system).

A stick that was plugged in while the system runs is in use, because its files are in `/media`. `umount` it first. The disk needs room for the system twice, because an [update](../update/README.md) goes beside it, and about 150 MB more. `--name`, `--zone`, `--password` with `--keyboard`, and `--plain` answer the others in advance. Nothing answers the last one: there is no option that erases a disk without asking. The program `Install OMG OS` in the desktop asks the same in a [window](../../apps/installer/README.md). `--list` shows the disks and ends.

What is copied is `/bin` and `/usr`, the directories that are the system's, and all of it belongs to root. Files that people made stay where they are, so do the example programs of the small image. `/etc/hostname`, `/etc/timezone` and `/etc/localtime` keep the answers. The login screen begins with the keyboard that was chosen for the password of the disk, and without one with the keyboard in use here (`--keyboard` names another): a password that somebody makes up there is typed on the keys that they see. There is no question about people: a system that was just installed asks who uses it when it starts for the first time.

## Beside another system

OMG OS can live on the same disk as Windows or Linux, in space that no partition uses. **Nobody has done this on a real computer yet.** It was tried in QEMU, with a disk that is divided as Windows does it and with a real Linux that starts through GRUB.

Before that:

1. **Copy the files of the other system somewhere else.** A mistake in a partition table makes a whole disk unreadable, and this is new.
2. **Make space.** The installer makes no partition smaller. Windows does that itself: *Disk Management*, right click on `C:`, *Shrink Volume*, and leave what becomes free *unallocated*. 2 GB are enough to look around, 20 GB for real use.
3. **If Windows encrypts its disk (BitLocker), have the recovery key at hand** (it is at [aka.ms/myrecoverykey](https://aka.ms/myrecoverykey) for a Microsoft account), and suspend BitLocker while you change things. It may ask for that key when Secure Boot has been switched off.
4. **Switch Secure Boot off** in the setup of the firmware, because OMG OS is not signed.
5. **Switch Windows off completely**: hold Shift while you click *Shut down*. Otherwise it only sleeps ("Fast Startup") and still has its files open.

Then start from the stick, *from UEFI*, choose the disk, choose its free space, and type `add to sdb`. The words for erasing are others.

```
  1  use the 315 MB of free space on sdb, and keep everything else that is on it
  2  erase all of sdb
Which of the two? 1 or 2, or nothing to stop.
```

From then on the computer shows for five seconds what there is, and then starts OMG OS. A number starts another system, Enter starts OMG OS at once, and any other key stops the clock. [`omg-start`](../firmware/README.md) changes the seconds and the order, and can start another system once.

It gets the largest piece of free space, and in it three partitions of its own. It writes nothing else on the disk but the table of partitions: not to the other partitions, not to the one that Windows starts from, and not to the start code of a BIOS. The table is changed last, first the copy that does not count and then the one that does, one sector at a time. `tests/fixtures/os/beside-rules.omg` lets every single write fail, and loses it, and compares every byte of the others.

It refuses a disk that

- is divided for a BIOS (MBR), or has such a table beside its GPT, or was found by a computer that did not start from UEFI,
- has a damaged table, or partitions that lie on each other,
- is a dynamic disk of Windows, which has a table of its own that would not know of ours,
- has an OMG OS already, or too little space in one piece,
- can be pulled out. Of such a disk a computer starts what it finds first, and that is the other system.

To get rid of OMG OS again, delete its three partitions with the tools of the other system. Windows shows them in *Disk Management* as partitions without a file system, and does not give them letters. The entry in the firmware does no harm; an OMG OS on a stick can remove it with `omg-start --remove`, and most firmwares can in their setup.

## Repairing

"Repair the system on it" in the [installer's window](../../apps/installer/README.md), or `admin omg-install --repair`, on a computer that was started from a stick, makes a disk with OMG OS start again. The command shows the disks, asks which one, and at last to type `repair sdb`. Then it puts the system of the stick on that disk, beside the one that is there, and writes again whatever is missing or damaged of the partition tables and the programs that start a disk. Everything in `/home` and `/etc` stays. For a disk with encrypted files it asks for the password first, and they stay encrypted.

It refuses a disk whose files are damaged, because a repair would write to them, and one that something else has been put on since: other partitions, or another filesystem over its beginning. `admin fsck --mend sda3`, with the partition that `admin fsck --list` shows, [puts such files in order](../check/README.md) as far as that can be done, from the stick too. A system with damaged files often still starts, and a [backup](../../backup/README.md) made there before has all that can be read and names the rest. The EFI partition is made anew unless it is exactly as the installer left it, so files that somebody else put there are lost.

A repair also puts OMG OS on the [list of the firmware](../firmware/README.md) again, in front of the others, as installing does. Some computers start nothing from a built-in disk that is not on it, and other systems like to put themselves first. For how many seconds the others are shown stays as it was. A disk that can be pulled out is not put there.

## On Linux, macOS and Windows

There it makes an image, for a virtual machine or to be written to a disk later:

```sh
bin/omg --build tools/os/install/install.omg omg-install
./omg-install --from omgos.img --image disk.img --size 4G
```

With `--beside` it goes into the free space of an image that is there and keeps the rest. With `--password FILE` the files in it are encrypted, with the first line of FILE for a password, which is typed on an American keyboard unless `--keyboard` names another one. The login screen begins with that one, too. The file takes up only what is in it, not all of its size. A file that is there already is only written to after `erase disk.img`, and never when it is the one that is installed from.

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

Beside another system the same three, one behind the other, begin where the free space does, and there is no stage 1. The first two have types of their own, so that no other system takes them for its own: `278e90ba-7f4f-42d8-9aa4-86831559fb35` and `132c7def-4a2c-4991-a219-620d69838f79`. Why is in [decision 29](../../../docs/adr/0029-beside-another-system.md).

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
| `enter.omg` | Afterwards: tells the firmware what to start, with [`../firmware/menu.omg`](../firmware/README.md) |

`tests/run.sh os` tests the Linux side, and `tests/run.sh os-boot` installs onto an empty disk in QEMU and starts from that disk alone.

## Left out

- Making a partition of another system smaller, or using one that is there.
- Beside another system on a disk that is divided for a BIOS.
- A second IDE disk: the kernel's IDE driver knows only the first one. SATA, NVMe and USB disks are all seen.
- Encrypting a disk that has files on it already.
- Secure Boot, RAID, SATA disks with sectors of 4096 bytes.
