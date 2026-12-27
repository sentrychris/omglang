# Reports of crashes

When the kernel of OMG OS stops with a fault, or the computer hangs and somebody restarts it, `omg-crash` keeps what the kernel had said. When a signal such as `SIGSEGV` ends a program, it finds out why and where:

```
$ omg-crash
1  2026-12-27 12:00  the computer came to no proper end
2  2026-12-26 11:48  /bin/stopped: SIGSEGV: it used address 0x18, where it has no memory. That is what happens with a pointer that was never set.
3  2026-12-26 11:03  the kernel stopped with a fault: page fault: read from 0x0 in task sys/netd (pid 7) at rip 0xFFFFFF8000012345
$ omg-crash show 2
```

The reports are text files in `/var/log/crash`, and the log viewer shows them too. The first lines say what happened, when and why. Below them is, for the kernel, what it had said until then, the names of the procs that called each other last among it. For a program it is where each of its threads was and from where that was called, the registers, and the files that it was made of:

```
#0   looks_at+0x9                         /bin/stopped, 0x13d
#1   goes_through+0x27                    /bin/stopped, 0x186
#2   main+0x6f                            /bin/stopped, 0x20e
```

The number behind a file is the place in it, for `addr2line` and the like. A report of a program can be read by its user and by root, because what the program was started with can be private.

The [desktop](../desktop/README.md) offers to open a new report of one of your programs in Logs. It shows only the name of the program until you choose "Open report". It skips reports that were there when the desktop started and any that only root can read.

`omg-crash read FILE` says the same about a core file, also about one from Linux. OMG OS writes such files when it is told to, see [Programs](../os/README.md#programs).

## How it works

1. The kernel writes its log to a fixed place in memory as well, line by line ([`laststop.omg`](../os/kernel/laststop.omg)). A restart does not wipe it, as long as the computer has power.
2. The next kernel finds it there, and shows it as the files that Linux has for this, `/sys/fs/pstore/dmesg-ramoops-0` after a fault and `console-ramoops-0` when the computer came to no proper end.
3. `omg-crash --service` runs once when the computer starts. It makes a report of each such file. When that is safely on the disk, it removes the file.

So nothing is written to a disk by a kernel that is broken. The price is that a computer that was switched off in between has no report.

With programs it is simpler, because the kernel is well:

1. The service has told the kernel to start `omg-crash --program` when a signal ends a program that way (`/proc/sys/kernel/core_pattern`). It gets the registers on its standard input and takes the stacks of the threads from `/proc/N/mem`, while the program still stands there. That goes to the disk, and the kernel can let go of the program.
2. The files that the program was made of have the names of its procs, and tables that lead from each place to where it was called from ([`elf.omg`](elf.omg), [`chain.omg`](chain.omg)). Such a file can hold anything, so this part has only the rights of the program's user, and 20 seconds. Those of root's programs are read as `nobody`.
3. The report is written.

There are at most three reports of the same program for the same user, and when those are from the last minute, no more are made. Nobody has more than half of all reports of programs. Of a program that said that nobody may look into it (`PR_SET_DUMPABLE`) there is none, and those of programs that were somebody else before, as many services were root, are for root only.

The service also has the computer start again by itself half a minute after a fault: it writes to `/proc/sys/kernel/panic`. Until then the screen shows what went wrong.

`/etc/crash.toml` can have it otherwise. These are the values without the file:

```toml
restart = 30    # seconds after a fault; 0: stand still until somebody comes
keep = 20       # so many reports
programs = 50   # and so many of programs; 0: none are made
```

## Limits

- Nobody has tried it on a real computer. Whether memory keeps what it had while the computer restarts is up to its firmware. In QEMU it does, with SeaBIOS and with OVMF.
- The memory holds 16 KiB of the log. What came before that is in `/var/log/kernel.log`, up to the last second or so.
- Linux executables from `omg --build` carry the names of their procs.
  After `strip` removes the names, a report may have only addresses.
  For code that a program writes while it runs, as Java and Node.js do,
  the list of callers may also end early.
- Of a stack only the 64 KiB that were used last are looked at, and at most 200 callers.
- With the service running, `ulimit -c unlimited` alone leaves no core file. `programs = 0` and a restart, or `echo core > /proc/sys/kernel/core_pattern`, give that back.

The tests are `tests/run.sh crash desktop-shell` and the part `panic` of `tests/run.sh os-boot`.
