# OMG System monitor

Which processes run and what they use, and how busy the processors, the
memory, the network and the disks are.

```sh
bin/omg --build tools/apps/monitor/monitor.omg omg-monitor
./omg-monitor
```

It reads the files that Linux makes up in `/proc`. OMG OS is going to
have the same ones, and Windows has none: there the window opens and has
nothing to show. Building it through C gives a program that cannot open
a window yet.

## Processes

Everything is read again once a second; View, Read again, changes that
or pauses it. The process that you have chosen stays chosen, wherever
its row goes. Two clicks or Enter show more about it: its command, how
long it has been running, who started it.

- **Processor** is a share of all processors together, so that the
  column adds up to the number at the bottom. A program with one thread
  on a machine with four has 25% at most.
- **Memory** is what the process has in memory now, with what it shares
  with others. The column adds up to more than is used.
- **End** (Del) asks the process to end, and **End by force**
  (Shift+Del) does not ask. Both want an answer from you first. Whether
  the process is still the same one is checked again before it is ended,
  since numbers are used again. OMG has no call for this yet: it is done
  by the program `kill`, or by the shell.
- The search field takes words, all of which have to be in the name, the
  command, the user or the number.
- Parts of the kernel are only shown if you ask for them in the View
  menu, and cannot be ended.

## Resources

A graph each for the last minute, ten minutes or hour. Hold the pointer
over one to read what it was then. Where there are more seconds than
pixels, a point is the highest of those that it stands for.

- **Memory** in use is all of it, less what programs could still get
  without anything being moved to swap. Copies of files that the system
  keeps because there is room are not in use.
- **Network** is what goes through network cards. What a machine sends to
  itself is left out, and so are bridges and other cards made of
  software, as their bytes go through a real one as well.
- **Disks** are whole disks. Partitions, and disks that are made of
  others, would count the same bytes twice.

1 KB of memory is 1024 bytes; 1 kB for the network and disks is 1000, as
those who sell them count.

## What it reads

For systems that want to be watched: these files, and only these fields.
One that is missing leaves its numbers at 0.

| File | What is taken from it |
| ---- | --------------------- |
| `/proc/stat` | the lines `cpu` and `cpu0`, `cpu1`, ...: the first 8 numbers |
| `/proc/meminfo` | `MemTotal`, `MemAvailable` (or `MemFree`), `Buffers`, `Cached`, `SReclaimable`, `SwapTotal`, `SwapFree` |
| `/proc/PID/stat` | the name in brackets, the state, and fields 4 (parent), 9 (flags), 14 and 15 (time used, in hundredths of a second), 20 (threads), 22 (start), 24 (pages in memory). All fields up to 24 have to be there |
| `/proc/PID/status` | `Uid`, the second number |
| `/proc/PID/cmdline` | the command |
| `/proc/net/dev` | bytes received and sent, the numbers 1 and 9 after the name |
| `/proc/diskstats` | the name, and sectors read and written, fields 3, 6 and 10 |
| `/proc/uptime`, `/proc/loadavg` | the first number |
| `/proc/cpuinfo` | `model name`, the first one |
| `/proc/self/smaps` | `KernelPageSize`, the first one; 4 KB if there is none |
| `/proc/sys/kernel/` | `hostname`, `ostype`, `osrelease` |
| `/etc/passwd` | the names of users |
| `/sys/class/net/NAME/device` | whether it exists: then it is a real card |

The first three are read every time, a process's `status` and `cmdline`
when it is new or has another name, and again every ten seconds. On a
machine with 90 processes and four processors at 2.1 GHz a reading takes
2 ms, and drawing the window another 1 to 2 ms.

## Limits

- How full a disk is, is not shown: OMG has no call that tells.
- Nothing about graphics cards, temperatures or batteries.
- Processes are a list, not a tree of who started whom.

## Files

| File | |
| ---- | - |
| [`monitor.omg`](monitor.omg) | the program |
| [`system.omg`](system.omg) | reads `/proc`, and ends processes |
| [`pages.omg`](pages.omg) | the window |
| [`graph.omg`](graph.omg) | graphs, and numbers as text |

Tests: `tests/run.sh monitor` ([`tests/monitor/`](../../../tests/monitor/README.md)).
