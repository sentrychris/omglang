# Install OMG OS

A window that puts OMG OS on a disk of the computer it runs on. It is in
the list of programs on OMG OS and makes sense nowhere else.

What is written where, and what keeps other disks safe, is told in
[`tools/os/install/README.md`](../../os/install/README.md). This is only
another way to answer its questions:

1. **The disk.** All of them are shown, with what is on them, and with
   the reason when one cannot be chosen. On one with another system, OMG OS
   can use the free space and [keep the rest](../../os/install/README.md#beside-another-system);
   that is chosen to begin with, and erasing all of it is the other choice.
2. **The computer**: its name, and where it is.
3. **Encryption**: whether the files shall be [encrypted](../../os/crypt/README.md),
   and then the keyboard that the password is typed on when the computer
   starts, and the password, twice. The keyboard begins with the one of
   whoever is logged in. Another one is for the desktop as well from then on,
   and forgets what was typed: the same keys write other signs on it, and
   the disk would have another password than the person thinks. A password
   that the keyboard cannot write is refused. The login screen of the new
   system begins with this keyboard, and without encryption with the one of
   whoever is logged in.
4. **The last question.** The disk once more, what will be lost or what
   stays, and the words `erase sdb` or `add to sdb` to type. Only then the button works, and Enter does
   not push the one that erases.
5. It writes, and reads everything back.

A disk that has OMG OS already can be **repaired** instead, when it does
not start any more: "Repair the system on it…" on the first page. It gets
the system that the computer runs now, beside its own, and keeps all files
and settings ([how](../../os/install/README.md#repairing)). If they are
encrypted, the password of the disk is asked for. The computer starts it
first again, also where it had forgotten about it. When its files are
damaged there is no such button, and the window says why. The other one,
"Go on", erases the disk in both cases, and the window says that too.

The window runs as whoever is logged in and writes to no disk itself.
`omg-install --talk` does that as root, after the password of somebody
who may change the system. It compares the words again, and holds on to
the disk whose contents the last question has shown. While it writes, the
window cannot be closed.

| File | What it is |
| ---- | ---------- |
| `installer.omg` | The program |
| `window.omg` | The pages |
| `pipes.omg` | A program that runs beside a window |

Tests: `tests/run.sh installer`. A user goes through all pages without a
screen, with the real program behind the window and disks that are only
in memory. `tests/run.sh os-install` installs from the
desktop in QEMU and starts the new disk.
