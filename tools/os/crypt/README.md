# Encrypted disks

A disk with OMG OS on it can be encrypted. Then nobody can read the files on it without a password, which the computer asks for whenever it starts. The reasons for how that is done, what was checked, and **what it does not protect from** are in [decision 15](../../../docs/adr/0015-encrypted-disks.md). In short: it helps when the computer is switched off and somebody takes it or its disk. Nobody outside the project has reviewed it, and it has run in QEMU only, not on a real computer.

## On a computer with OMG OS

The [installer](../install/README.md) asks whether the files shall be encrypted. Later that cannot be changed, except by installing again.

When the computer starts, a screen asks for the password. A computer without a screen does not need one: type it all the same.

| Key | What it does |
| --- | ------------ |
| Enter | Tries what was typed. That takes about two seconds |
| Tab | Shows the password, or hides it again |
| Up, Down | Another keyboard, if the one that is shown is not yours |
| Logo + Space | The other alphabet, for a keyboard that has two |
| Esc | Begins again |
| F12 | Switches the computer off |

"Encrypted disk" in the [settings](../../apps/settings/README.md) shows the passwords and changes them. So does `admin omg-disk`:

| Command | What it does |
| ------- | ------------ |
| `omg-disk --change` | Another password in place of one of them |
| `omg-disk --add` | One more, for somebody else |
| `omg-disk --recovery` | One that is drawn at random, 32 letters, to be written down. Capitals, spaces and hyphens do not matter when it is typed |
| `omg-disk --remove NUMBER` | One of them does not open the disk any more. The last one stays |
| `omg-disk --keyboard NAME` | The keyboard that they are typed on when the computer starts, as in `de` |

In the settings a new password can have the name of whom it is for. That is written in front of the files, where everybody who has the disk can read it.

**If all of them are forgotten, the files are lost.** There is no other way in, for us neither.

A password that was removed still opens a copy of the disk that somebody made before. The files are encrypted with a key that is drawn once, and every password only opens that key. If somebody may have such a copy and the password, install again.

## On Linux

The partition is LUKS2, so `cryptsetup` opens it. The first 16 MiB are the header, and OMGFS begins behind it:

```sh
sudo cryptsetup open /dev/sdb3 omgos          # or: losetup -P -f --show disk.img, and /dev/loop0p3
```

Linux does not know OMGFS, so that gives the decrypted partition and not yet the files.

What `cryptsetup luksFormat` makes can be opened here, if it is AES-XTS with 256 bits (`--key-size 512`) and Argon2id, which it takes by itself, or Argon2i, which it took before version 2.4, with 512 or 4096 bytes encrypted together (`--sector-size`). Here that is as many as a sector of the disk has; `cryptsetup` often takes 4096 on a disk with sectors of 512 bytes too. Others are refused with a reason, but [`omg-mount`](../foreign/README.md) can read many of them. A password that was made with much memory (`--pbkdf-memory`, which `cryptsetup` chooses by itself, up to 1 GiB) can only be tried on a computer that has twice as much.

## An encrypted disk by hand

The kernel only knows keys. A root program tells it one by writing a line to `/dev/crypt`, and gets a disk:

| Line | What it does |
| ---- | ------------ |
| `open sda3 32768 0 KEY` | What is in `sda3` from sector 32,768 on becomes `/dev/crypt0`. The 0 is its size in sectors: all that is left. KEY is 128 hexadecimal digits: the key for the data, then the one for the sector numbers. With ` 4096` behind it so many bytes were encrypted together, and not 512; the numbers in the line are sectors of 512 bytes all the same |
| `close crypt0` | Forgets the key. Refused while something on it is in use |
| `root crypt0` | The files of the system are there. Only before the first program of the system runs |

`/proc/crypt` has a line for each one that is open: its name, the disk it is on, the first sector and how many there are. After that `mount /dev/crypt0 /media/files` works as with other disks. While `crypt0` is there, `sda3` cannot be written to by anybody else. When the stick that it is on is pulled out, the key is forgotten. For USB sticks there is [`omg-sticks`](../sticks/README.md), and a window in the desktop.

What is written in front of the files is there twice. With either copy the computer starts. `omg-install --repair`, and every change that `omg-disk` makes, writes both again.

## The parts

| File | What it does |
| ---- | ------------ |
| `luks.omg` | The header: makes, reads, and changes it. Whatever is cut off while a password changes, at least one of the two works |
| `passwords.omg` | What a password has to be like, and what one try costs |
| `recovery.omg` | Recovery keys |
| `disk.omg` | `omg-disk` |
| `talk.omg` | `omg-disk --talk`, for the settings: requests and answers as lines of JSON |
| [`../unlock/`](../unlock/) | What asks when the computer starts: `unlock.omg`, `typing.omg` (keys become characters), `view.omg` (the screen). It is `/bin/init` of `unlock.img`, a filesystem of its own that the kernel takes into memory |
| [`../kernel/crypt.omg`](../kernel/crypt.omg) | `/dev/crypt`, the disks that it gives, and where `unlock.img` comes from |
| [`../kernel/aes.omg`](../kernel/aes.omg) | AES-256-XTS in the kernel |
| [`../../lib/`](../../lib/) | `argon2.omg`, `blake2b.omg` and `xts.omg` for programs |

To look at the screen that asks without starting anything: `unlock --root DIR` on Linux, with a directory that has what it wants of `/dev`, `/proc` and `/sys`.

`tests/run.sh os` checks the ciphers and the format, exchanges disks with `cryptsetup`, cuts the power at each step of a new password, reads headers with anything in them (`crypt_test strangers NUMBER SEED` for more of them), and lets each write of an encrypted installation fail. `tests/run.sh os-boot`, part `crypt`, starts encrypted disks from a BIOS and from UEFI, types wrong and right passwords, updates and repairs one, and pulls out an encrypted stick.

## Left out

- Encrypting or decrypting a disk that has files on it.
- Anything that notices a changed disk or a changed kernel.
- Other ciphers than AES-XTS, and other ways to a key than Argon2.
