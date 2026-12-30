# Logging in

What stands between switching the computer on and the desktop: who you
are, and what you may do. [ADR 10](../../docs/adr/0010-users-and-logging-in.md)
says why it is like this.

| File | What it is |
| ---- | ---------- |
| [`login.omg`](login.omg) | `/bin/omg-login`, a service that runs as root: checks passwords, starts sessions, does what only root may do |
| [`greeter.omg`](greeter.omg), [`screen.omg`](screen.omg) | `/bin/omg-greeter`, the login screen: the program, and what is on it |
| [`ask.omg`](ask.omg) | How other programs talk to the service, and all that it can be asked |
| [`rights.omg`](rights.omg) | The same for programs with a window, with the question for the password |
| [`face.omg`](face.omg) | The sign and the name of a person |
| [`disks.omg`](disks.omg) | Which of the computer's own disks have files of Windows, Linux or a Mac, for the file manager |
| [`sticks.omg`](sticks.omg) | USB sticks with FAT belong to who is logged in, which encrypted ones wait for a password, and which have files of Windows, Linux or a Mac that [`omg-mount`](../os/foreign/README.md) shows, as long as somebody is logged in |
| [`asroot.omg`](asroot.omg), [`frames.omg`](frames.omg) | A program that somebody runs as root with the command `admin`, on a terminal of its own, and how that terminal travels over the connection |

[`tools/lib/users.omg`](../lib/users.omg) reads and writes `/etc/passwd`,
`/etc/group` and `/etc/shadow`, and [`tools/lib/crypt.omg`](../lib/crypt.omg)
is the scheme for passwords. Both work for a system in another directory
too, which is what an installer needs:

```omg
import "tools/lib/users.omg" as users

users.add("/mnt/new", "ada", "Ada Lovelace", "secret", users.MAY_ALL)
```

The home directory is made when somebody logs in for the first time.

## What happens

1. `/bin/init` starts `omg-login`. It starts a window server and
   `omg-greeter`, both as the user `desktop`.
2. On a new system the login screen asks for the first person's name
   and password. Otherwise it asks who you are, and for your password.
3. Both programs end. The service makes `/run/user/NUMBER`, starts a
   window server for the person, and `omg-shell` on it, in their home
   directory. It starts the shell again when it crashes.
4. When the shell ends, the service ends everything that the person has
   left running, but not what crond has begun ([`tools/cron`](../cron/README.md)), and begins again with 1.

The login screen looks like the desktop of the last person who logged
in: theme, size, clock, and what is printed on the keys, and the same help
for eyes, ears and hands is on. That is kept in `/etc/login`. The
[screen reader](../desktop/reader/README.md) can also be turned on here,
with the logo key, Alt and S, before there is anybody; whoever logs in
then has it on their desktop too. On an [encrypted disk](../os/crypt/README.md)
the service also notes the language beside the passwords, with
`omg-disk --language`, so that the computer asks for the password in it.

A single person without a password does not see the login screen when
the computer has just been switched on. On a system that was started
[from a stick](../os/stick/README.md) for a try there is nobody yet, and
nothing stays, so the service makes such a person, `guest`.

`/run/login/up` is there as long as somebody can use the screen: when the
login screen or a desktop has run for five seconds, until it ends. With
it a system that was just [updated](../os/update/README.md) knows that it
works.

## The locked screen

The logo key with L, "Lock" in the launcher, or ten minutes in which
nothing was done (the setting `lock`). Only somebody with a password can
lock their screen. A window that fills the screen, such as a film, keeps
it from being locked by itself.

The window server does it. One program asks for the lock, and from then
on only the windows of that program are shown and hear of the user. That
program is `omg-greeter --lock`, started by the shell, which locks the
screen for it until it is there: a password typed too early must not land
in the window that was in front. When it crashes,
the screen stays locked and black, and the shell starts it again; when
the shell crashes too, the service starts the shell and that finds the
screen locked. When the window server itself ends, which Ctrl+Alt+Backspace
does at any time, the session ends with it, and what comes next is the
login screen. What is typed until then goes nowhere.

Before sleep the [power service](../power/README.md) tells the login service,
which asks the window server to lock at once. The server starts with
`--login` and identifies itself on the login socket by its process number.
It waits for the reply before opening the display. If the lid closed and
opened again during startup, the reply still calls for a password.
Only that connection can confirm that the screen has been covered. The
login service then says it is ready. The power service waits at most two
seconds. The screen stays locked on waking or if sleep was cancelled.
If the screen was already locked, the greeter starts afresh. A password
typed before sleep cannot unlock the screen afterwards.
A guest without a password has no lock to set.

## In the session

| Name | |
| ---- | --- |
| `HOME`, `USER`, `LOGNAME`, `SHELL`, `PATH` | as everywhere |
| `XDG_RUNTIME_DIR` | `/run/user/NUMBER`, for sockets; nobody else can look into it |
| `DISPLAY`, `XAUTHORITY` | the window server, and the file with its secret |
| `PULSE_SERVER` | the sound server, where there is one |
| `OMG_LOGIN` | the socket of the login service |
| `OMG_POWER` | the socket of the power service, normally `/run/power` |
| `OMG_SESSION` | `first`, or `again` for a shell that is started again after a crash |

```sh
passwd                      # another password for yourself
id                          # who you are, and your groups
admin service restart sound # one program as root, after your password
admin                       # or a shell
```

## Trying it on Linux

Without root, everything runs as you, below a directory:

```sh
P=/tmp/try; mkdir -p $P/bin $P/root
bin/omg --build tools/login/login.omg $P/bin/omg-login
bin/omg --build tools/login/greeter.omg $P/bin/omg-greeter
bin/omg --build tools/desktop/shell/shell.omg $P/bin/omg-shell
bin/omg --build tools/desktop/server/server.omg $P/server
printf '#!/bin/sh\nexec %s/server --window --display $3\n' $P > $P/bin/omg-desktop
chmod +x $P/bin/omg-desktop
$P/bin/omg-login --root $P/root --same-user --bin $P/bin --display 9
```

## Limits

- Whoever takes the disk out of the computer can read it without any
  password, unless it was [encrypted](../os/crypt/README.md) when OMG OS
  was installed.
- The name that somebody logs in with cannot be changed, only the one that
  they are called by.
- Nobody outside the project has reviewed any of this.

Tests: `tests/run.sh login`, and a login on OMG OS itself in
`tests/run.sh os-system`.
