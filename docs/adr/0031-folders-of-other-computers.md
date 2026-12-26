# 31. Folders of other computers are ordinary directories, and a program of the user answers for them

2026-12-25. Accepted. Built, and tested on Linux and on OMG OS in QEMU against
OpenSSH and Samba. Never tried with Windows, a NAS or a Mac.

## Context

People keep files on a NAS, on a computer with Windows or on a server. A
desktop that cannot open them there makes them copy everything twice. The
other computer may be slow, asleep, or gone in the middle of a file, and what
it sends is not to be trusted.

## Decision

**A folder is mounted below `/net`**, so every program can use it, the shell
and `cp` too, and needs to know nothing about it.

**The filesystem is a program**, over FUSE as on Linux
(ADR 30). It has the rights of the user who
opened the folder, and nobody else can look into it. Root's part makes a
directory and mounts, 160 lines that never see a word of the other computer.
The login service starts it for whoever is logged in; there is no setuid bit.

**Nothing waits for ever.** A lost connection is made again without anybody
noticing. If that does not work within 10 to 20 seconds, programs get errors,
at once from then on. Programs with a window look at such folders in a second
process, because even a second is too long for a window.

**Two protocols**: SFTP, because every computer with SSH has it, and SMB
2 and 3, because Windows, Samba and every NAS have it. Both are written in OMG.
SMB 1 is left out: anybody on the way can read and change it.

**Cameras and phones are such folders, too** (2026-12-26): `usb://1-6` is the thing
that is plugged in there. The program that speaks with them has the rights of the user
as well, who may open these devices as a member of `plugdev`. One that is pulled out is not waited for:
the folder closes.

**Encrypted where the server can, signed otherwise.** An answer that is not
signed as agreed ends the connection. Somebody who asked to be let in by name
and is let in as a guest is told, and not connected: it may be another
computer.

**Passwords are asked for and not stored.** They are in the memory of one
process, never in an argument, an address or a file.

**What the kernel may believe is short-lived**: a second for names and sizes.
Written bytes leave behind the program's back, but `close` and `fsync` wait for
them and say if one did not get there.

## Why not something else

- *A client in the kernel*, as Linux has for SMB and NFS: faster, but then
  the bytes of a stranger are read with all rights, and a fault stops the
  machine. K40 has shown that FUSE is enough.
- *Addresses inside programs* (GVfs, KIO): `smb://` works in the file
  manager and nowhere else, or needs a second way to open files in each
  program.
- *`sshfs` and `mount.cifs`*: C, and the second is the kernel of Linux.
- *NFS*: rare at home, and it believes the numbers of users that others
  tell it.
- *Copies of everything that are matched later*, as cloud drives do: works
  without a network, and needs somebody to decide when two people have
  changed a file.

## Consequences

- Reading many small files is as slow as the way to them: a question for each.
- NTLM version 2 is the only login of SMB here. Somebody who hears it can try out
  passwords at home. Kerberos would be better and needs a server.
- FUSE has to stay as Linux has it, on OMG OS too.
- A store for passwords would save typing. It is a decision of its own:
  what opens it, and which programs may ask it.
