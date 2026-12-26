# Reports of crashes

When the kernel of OMG OS stops with a fault, or the computer hangs and somebody restarts it, `omg-crash` keeps what the kernel had said:

```
$ omg-crash
1  2026-12-27 12:00  the computer came to no proper end
2  2026-12-26 11:03  the kernel stopped with a fault: page fault: read from 0x0 in task sys/netd (pid 7) at rip 0xFFFFFF8000012345
$ omg-crash show 2
```

The reports are text files in `/var/log/crash`, and the log viewer shows them too. The first lines say what happened, when and why; below them is what the kernel had said until then, the names of the procs that called each other last among it.

## How it works

1. The kernel writes its log to a fixed place in memory as well, line by line ([`laststop.omg`](../os/kernel/laststop.omg)). A restart does not wipe it, as long as the computer has power.
2. The next kernel finds it there, and shows it as the files that Linux has for this, `/sys/fs/pstore/dmesg-ramoops-0` after a fault and `console-ramoops-0` when the computer came to no proper end.
3. `omg-crash --service` runs once when the computer starts. It makes a report of each such file. When that is safely on the disk, it removes the file.

So nothing is written to a disk by a kernel that is broken. The price is that a computer that was switched off in between has no report.

The service also has the computer start again by itself half a minute after a fault: it writes to `/proc/sys/kernel/panic`. Until then the screen shows what went wrong.

`/etc/crash.toml` can have it otherwise. These are the values without the file:

```toml
restart = 30    # seconds after a fault; 0: stand still until somebody comes
keep = 20       # so many reports
```

## Limits

- Nobody has tried it on a real computer. Whether memory keeps what it had while the computer restarts is up to its firmware. In QEMU it does, with SeaBIOS and with OVMF.
- The memory holds 16 KiB of the log. What came before that is in `/var/log/kernel.log`, up to the last second or so.
- Programs that crash get no report yet, only a line in the kernel's log.

Tests: `tests/run.sh crash`, and the part `panic` of `tests/run.sh os-boot`.
