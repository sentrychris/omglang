# Folders of other computers, cameras and phones

Shows a directory of another computer below `/net`, so that every program can read and write
there: over SSH, or as Windows, Samba and boxes with disks for the network (NAS) share them.
The files of a camera or a phone on USB are there in the same way.

```sh
bin/omg --build tools/folders/folder.omg omg-folder

./omg-folder open sftp://ada@nas/srv/music      # -> /net/nas-music
./omg-folder open smb://nas/photos              # -> /net/nas-photos
./omg-folder open usb://1-6                     # -> /net/Google_Pixel_8
./omg-folder find                               # who has folders for others here, and what is plugged in
./omg-folder shares smb://nas                   # and which ones
./omg-folder list
./omg-folder close /net/nas-music
./omg-folder --window                           # all of it in a window
```

Questions, such as the one for a password, come on the terminal. A script answers them with a
program that `SSH_ASKPASS` names, as with [ssh](../ssh/README.md).

The [file manager](../apps/files/README.md) shows open folders at the left, and opens the
window from its menu Go. Why things are as they are is in
[ADR 31](../../docs/adr/0031-folders-of-other-computers.md).

## Who does what

One program is all of these, by its first argument:

| Process | Rights | What it does |
| ------- | ------ | ------------ |
| `omg-folder open` or the window | of the user | asks for what is wanted, and shows questions |
| `--mount` (`lib/root.omg`) | root | makes the directory, mounts, and unmounts. The login service starts it for whoever has logged in |
| `--serve` (`lib/user.omg`) | of the user | answers the kernel and speaks with the other computer, as long as the folder is open |
| `--watch` (`lib/root.omg`) | root | only for `usb://`: waits until `--serve` has ended, and takes the empty directory away |
| `--login` (`lib/login.omg`), `--reach` | of the user | agrees on keys and logs in with SSH; looks for a computer. These take long, and nobody who answers the kernel may wait |

`/dev/fuse` is opened by root and handed on. What the other computer sends is only read by a
process with the rights of the user, and the kernel lets nobody else into the folder.

In that process the parts lie on top of each other, and each knows only the one below:

| File | |
| ---- | --- |
| [`tools/lib/fuse.omg`](../lib/fuse.omg) | what the kernel asks and gets (FUSE 7.31) |
| `lib/tree.omg` | numbers for names, what is known and for how long, reading ahead, writing behind |
| `lib/steady.omg` | a new connection when one is lost, with open files opened again; errors in time |
| `lib/sftp.omg`, `lib/smb/files.omg` | files, by paths, in the words of the other side |
| `lib/by_ssh.omg`, `lib/by_smb.omg` | one connection and the login |
| `lib/by_usb.omg` | a camera or a phone. What it says is in [`tools/usb`](../usb/README.md), with `omg-usb-talk` beside `omg-folder` for the calls that OMG has no name for |
| `lib/smb/link.omg`, `ntlm.omg`, `sums.omg`, `wire.omg` | SMB 2.0.2 to 3.1.1, signed and encrypted |

None of them ever waits: they are asked with a proc for the answer, and `lib/serve.omg` waits for
the kernel and the other computer at the same time.

## When the other computer is gone

- A connection that breaks is made anew, and what was asked is asked again. Programs notice
  nothing if that works within 10 seconds, or 20 if the line is only silent.
- After that they get an error, and at once from then on, until it is back.
- What a program has written and the other computer has not taken gives an error at the next
  `write`, `fsync` or `close`.
- `omg-folder close -f` works always, also when a program still uses the folder.
- A camera or a phone that is pulled out does not come back as the same: its files have
  other numbers then. So its folder closes by itself, within a second.

## Passwords

They are asked for on the terminal or in the window, and are in the memory of the program that
answers for the folder, which needs them when the connection was lost. They are in no file, no
log and no argument of a program. An address with a password in it is turned down.

SMB sends no password, but somebody who hears the login (NTLM version 2) can try out passwords
at home until one fits. A long one helps; with `sftp://` that is not possible.

## What is different from a disk

| | `sftp://` | `smb://` |
| - | --- | --- |
| Rights and owners of files | the rights are those there; everything looks as if it belonged to you | none; a file can only be marked as not to be written |
| Second names of a file (hard links) | cannot be made | cannot be made |
| Links | yes | those of Windows are read; new ones only make sense to Linux, macOS and OMG OS |
| Names | large and small letters are two | `Cat` and `cat` are one file, as the server wants it |
| Renaming a directory while a file in it is open | works | does not |
| Locks between programs | only on this computer | only on this computer |

- Names of Windows and Macs can be longer than the 255 bytes that Linux and OMG OS have for one, such as 86
  Chinese characters. They are cut, and `~`, a number and their ending follow; over there they stay as they
  are ([how](../lib/long_names.omg)). Tried with a folder in memory, never with a real Windows or Mac.
- Other computers may change files, too: what is new there is seen here after a second at
  the latest.
- "Make it only if it is not there" can say that it is there when the connection broke just then,
  although it was this program that made it.
- With GNU `mv` on Linux, giving a file on `smb://` the same name in other letters says
  "same file". Ours does it.
- Servers with SFTP that take `Cat` and `cat` for the same file (macOS, Windows) are not recognised.
- On `usb://` nothing has rights, links or times that can be set. A phone shows its files only
  while it is unlocked and told to transfer them. Many devices only take whole files: those are
  sent when they are closed, so `close` can take long and is what gives the error. More about it
  is in [`tools/usb`](../usb/README.md#what-is-different-from-an-ordinary-disk).

## Who is found

`find` asks the service of [`tools/names`](../names/README.md) who says that it has files
(`_smb._tcp`, `_sftp-ssh._tcp`, `_ssh._tcp`), and everybody on the network for WS-Discovery,
which is the way of Windows. Whoever says nothing can be opened by its address.

## Limits

- **Only tried with** OpenSSH 9.6, our own `sshd` and Samba 4.19, from Linux and from OMG OS in
  QEMU, there with `omg-folder` as root and not through the login service. Never with Windows, a
  NAS, a Mac, or over a slow or real network. Finding was tried with Avahi, wsdd and our own
  `namesd`, on Linux.
- **Never with a real camera or phone**, only with imitated ones, on Linux 6.8 and OMG OS.
- **No outsider has reviewed the cryptography** of SMB here. It gives the numbers of
  Microsoft's documents, of the RFCs and of OpenSSL, and Samba understands it.
- Not there: SMB 1, on purpose; Kerberos, for companies; folders that lead on to another server
  (DFS); sharing folders of this computer other than with `sshd`; opening folders again by
  themselves after logging in.
- It needs `/dev/fuse` in the kernel, with writing. Linux has it.
- About 30 MB in 2 s to a server with encryption, and in 1.1 s back, on one computer.

## Tests

`tests/run.sh folders`. The parts by themselves; 3,000 recorded talks with OpenSSH and Samba in which
something is wrong; and mounted folders, where random calls must give the same as beside them on
an ordinary disk. That part needs root and Linux's `/dev/fuse`, and Samba for half of it.

`tests/usb/folder.omg` mounts an imitated camera or phone in the same way, without USB.
The watcher also has a test without FUSE in `tests/folders/parts.omg`. It checks what
happens when the kernel has already closed the folder or someone else has taken its place.

`tests/folders/calls.omg` makes, moves and removes files at random where it stands: only start it in an
empty directory.
