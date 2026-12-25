# 10. Users, passwords and logging in

2026-12-25. Accepted. Built, and tested on Linux and in QEMU. Nobody
outside the project has reviewed it, and it has not run on a real
machine.

## Context

Until now every program on OMG OS could do everything: read every file,
write to the kernel's own, read what is typed. The kernel can tell users
apart since K21's first half: it has numbers for users and groups,
permissions for files, and devices that belong to groups. Somebody has
to give the numbers names, ask for passwords, and start programs as the
right user. Programs that were tried on Linux expect the names and files
that they know from there.

## Decision

**The files are those of Linux**: `/etc/passwd`, `/etc/group`, and
`/etc/shadow`, which only root reads. People have numbers from 1000 on.
A number is never given out twice, because the files of somebody who was
removed stay. Init makes the files at the first start.

**Passwords are kept as SHA-512 crypt**, `$6$`, with 50,000 rounds and a
salt from the kernel. Every Linux can check what we write. A person may
do without a password; a computer with one such person logs them in when
it is switched on.

**One small service runs as root, `/bin/omg-login`**, and nothing that
it shows does. It starts a window server and a login screen as the user
`desktop`, who owns nothing. The login screen can only pass on what was
typed. When the password fits, both end, and the service starts a new
window server and the shell of the desktop as the person who logged in.

**Only the window server may use the screen and the keyboard.** It is
started with the group `video`; the person's other programs do not get
it. So a program cannot read what is typed into another by opening the
keyboard. (It can still ask the window server for a picture of the whole
screen, as every program can in X11.)

**What needs root goes through that service too.** It makes a socket for
everybody who is logged in, which only they can open, so it knows who is
asking. Anybody can change their own password and switch the computer
off. Those in the group `admin` can add people and set the network, after
they have said their password again; that holds for one connection. The
first person on a new system is in that group.

**There is no setuid**, which the kernel does not have on purpose: a
program never has more rights than whoever started it.

**Services say who they run as**: `user = "sound"` in their file. The
sound server is the first; its socket is open to the group `audio`.

## Why not something else

- **A window server that runs all the time, as root or as `desktop`**, as
  on many Linux systems. Then it has to read the settings of whoever is
  there, and a session leaves its windows and its clipboard behind for
  the next. A new one for each session starts in a tenth of a second.
- **yescrypt or Argon2** are better against people with many graphics
  cards, because they need memory as well as time. They are also much
  more code that nobody has reviewed. SHA-512 was here already, for TLS.
  The kept form begins with the name of the scheme, so another one can
  come next to it, and old passwords go on working.
- **`sudo`, a program with setuid.** It runs in surroundings that the
  attacker prepares, and most of its history is about that. A service
  that is asked runs in its own.
- **Our own format for people.** `ls`, `ps`, and every program that comes
  from Linux read these files.

## Consequences

- After a wrong password the next one has to wait: half a second twice,
  then 1, 2, 4 seconds and so on up to 30. This counts for the whole
  computer, not for each name.
- These passwords do not encrypt anything. Whoever can start the computer
  from another disk reads everything, unless the disk was [encrypted](0015-encrypted-disks.md).
  The passwords protect against people who sit down at a running computer,
  and against programs.
- When somebody logs out, all of their programs end.
- `admin PROGRAM` runs one program as root, after the password. The
  service starts it, on a terminal of its own, and passes on what is
  typed and what is written. So it gets nothing from the user but its
  arguments, the directory and the size of the terminal, and other
  programs of the user cannot type into it. A window that it opens is on
  the user's desktop, though, where they can.
- The screen is locked by the window server, not by a window that lies
  over the others: X11's lockers are such windows, and when one crashes
  the desktop is open. Here a crash leaves a black screen, until the
  shell has started the locker again. Programs of the same user can still
  end the session, but nobody at the keyboard can go around the password.
- The kernel's own terminal runs every command as root and asks nobody
  who they are. So it takes no keys while `/bin/init` runs, also in the
  second between two window servers. To work there the computer has to be
  started with `init=none`, which whoever holds the computer can do, as
  above.
- FAT knows no owners. The service gives the sticks below `/media` to
  who is logged in, within a second, and to root when they log out. A
  stick with a filesystem that has owners is left as it is.
