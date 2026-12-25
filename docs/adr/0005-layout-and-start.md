# 5. How OMG OS is laid out, and what starts what

2026-12-25. Accepted. The first program is built and tested on Linux
([`tools/init/`](../../tools/init/README.md)). The kernel does not start
it yet; tried by hand on OMG OS, it runs there.

## Context

OMG OS boots into a desktop that is part of its kernel. Programs lie
in `/bin`, everything else lies where somebody put it, and nothing runs
in the background except what the kernel does itself. An installer (I2)
has to know what goes where. Updates that can be undone (I3) have to
know which files belong to the system and which to the person. And with
the desktop made of programs ([ADR 4](0004-the-desktop-is-programs.md)),
somebody has to start them, in the right order, and again when one of
them crashes.

## Decision

**Directories have the names they have on Linux**, because our programs
look for things there already. Each belongs to the system or to the
machine:

| Directory | What is in it | An update |
| --------- | ------------- | --------- |
| `/bin` | the programs that come with OMG OS; `omg` with its library and runtime beside it | replaces it |
| `/usr` | data of the system: `/usr/share/fonts/omg`, `/usr/lib/services` | replaces it |
| `/etc` | what somebody changed on this machine, and nothing else | keeps it |
| `/opt` | programs that were installed later, `/opt/bin` and `/opt/share` | keeps it |
| `/home/NAME` | a person's files, their settings in `.config` | keeps it |
| `/var` | what programs keep for themselves: `/var/log`, `/var/lib` | keeps it |
| `/tmp`, `/run` | files nobody needs after a restart; emptied at the start | |
| `/dev`, `/proc`, `/sys` | made up by the kernel | |

So a system without `/etc`, `/opt`, `/home` and `/var` is a fresh one,
and has to start. A default is written down in `/bin` or `/usr`, never
copied to `/etc`: a copy would hide every later change of it.

**The kernel starts one program, `/bin/init`, as process 1, and nothing
else.** When there is none it shows the desktop that it still has. Init
is an ordinary OMG program.

- **A service is a TOML file**, `/usr/lib/services/NAME.toml`, or one of
  the same name in `/etc/services`, which wins key by key. It names a
  program, the services that come before it, and a file that exists when
  it is ready.
- **`after` is an order and not a condition.** When the first service
  fails, the second is started all the same: a computer without a network
  still has to show its desktop.
- **Services are started again** when they end, after 0.2 s, and twice
  as long each time up to 30 s, until one of the runs lasts 10 s.
- **What they print goes to `/var/log/NAME.log`** with the time in front,
  through init, which limits how much that can be.
- **`service` is the command for all this**, over the socket `/run/init`.
  The desktop uses the same requests to switch the machine off. Services
  are stopped in the opposite order, and then the kernel is told, by
  writing to `/proc/sysrq-trigger`, which is Linux's name for it.

## Why not something else

- **Starting the desktop from the kernel**, as now. Then the kernel has
  to know the desktop, the sound server, and whatever comes next, and
  how to restart each.
- **A shell script**, as Unix did for a long time. Order, restarts and
  logs would be written anew for every service, and there is no command
  shell yet.
- **The files of systemd.** Its format is large, and to read a tenth of
  it would promise something we do not keep. Its good ideas are here:
  files that say what and not how, the machine's own on top of the
  system's, one place for logs.
- **`/System`, `/Applications`** and other new names. Every program
  that we try on Linux first would need to know two layouts.

## Consequences

- Nothing in `/bin` and `/usr` may be written to by a running system.
  Two copies of these and of the kernel are all that I3 has to manage.
- Init must not end. It keeps no state that it cannot find out again,
  and an error in a service's file, a request or a full disk ends up in
  its log.
- There is one person for each machine so far, and all programs run with
  all rights. Accounts and permissions (K21) will add who a service runs
  as.
- Programs that people install go to `/opt`, not `/usr/local`, since an
  update replaces `/usr` as a whole. `PATH` becomes `/bin:/opt/bin`.
