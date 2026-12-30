# The kernel of OMG OS: handoff, 2026-12-29

[`tools/os/README.md`](../../tools/os/README.md) says what the kernel does and what each file is
for. This page has what it does not say: the rules inside, how mistakes were found, what nobody
has tried, and what comes next.

## State

- Programs are Linux's x86-64 ELF files with Linux's system call numbers. Linux 6.8 is the
  reference: a difference that is not listed below is a mistake.
- Unmodified and with the same output as on Linux, by hand: Python, git, Perl, Ruby, PHP, gcc,
  clang, Go, Rust, gdb, strace, tmux, ffmpeg, Redis, nginx, PostgreSQL, Node.js 22, OpenJDK 21,
  tcpdump, nmap. Those files are too large, or GPL, so no suite has them. The Open POSIX test suite
  (1,640 programs) differed in one, about access times. They are kept since then, and nobody has
  run that suite again.
- **One real PC runs this**, [a laptop](disks-and-devices.md#the-first-laptop). All else was seen in
  QEMU, some in Bochs. In particular nobody has tried on real machines: whether the protection
  against Meltdown, Spectre 2 and MDS holds (`apart.omg`, `guesses.omg`; no emulator can show that
  nothing leaks), sleep and the lid (`tools/power`), whether the kernel's last words survive the firmware of a real PC
  (`laststop.omg`), and headsets on USB (`usb_sound.omg`). The kernel for ARM has run on one
  handheld ([its page](handheld.md)); its sound moved to `pcm.omg` after that and played without
  gaps in the emulated one only.

## Rules inside

Locks
- Interrupts off means having the one kernel lock. With interrupts on, two cores run kernel code at
  the same time. Never loop waiting for another core with interrupts off: it may need the lock.
- "I was the last one" is decided in the same moment with interrupts off in which the count goes
  down.
- Never take a lock for tasks (`net_acquire`, `fs_enter`, `tl_take`) with interrupts off. `fs_enter`
  is also the lock for the memory of programs that show files or have threads.
- All volumes share one way through a tree and its buffers, `/dev/shm` too. So everything that looks
  up, reads or changes a file has `fs_enter`, also while the kernel starts: tasks run beside it from
  `net_start` on. "BUG: a filesystem is used without its lock" in the log names who has not.
- Whoever looks up a program by its number (`proc_find`, `thread_find`) keeps interrupts off until
  done with it, and copies from and to the caller's memory before or after.

Locks of threads
- Who sleeps at a word (`futex.omg`) is a `Sleeper`: one in each thread, and an array for
  `futex_waitv`. Whoever wakes it takes it out of its list; it sees that at `of`, which is 0 then.
- The owner of a lock that lends (`lending.omg`) is known from the word as long as nobody waits, and
  from then on from those who wait. After any change of who waits, of who has it or of how urgent
  somebody is comes `lending_look(owner)`. How urgent a thread is itself is `TASK_OWN`, and what
  counts for its turn, with what is lent, `TASK_URGENT`.
- `ulend.omg` compares with Linux and has a part at random. In two moments OMG OS is kinder: giving
  back never says EAGAIN because somebody begins to wait just then, and taking never EINVAL because
  the owner has just ended.

Waiting
- A wait asks `called_away(p)` each time it wakes and returns `cut_short(done)`, or signals do not
  get through. What can be polled says so with `poll_wake_at(object)`, or epoll never tells.
- What follows epoll lists that are in other lists takes a number from `epoll_walk` and goes into
  each list once. How deep they lie is limited in both directions (`epoll_fits`): a task's stack in
  the kernel has 16 KiB, so nothing may call itself as often as a program likes.
- What a program gives can change until it is read for the last time. Copy it once and look at the
  copy. Where it has to be read twice (`pieces_size`, `pieces_copy`), what is missing is an error.
- Who makes a task ready calls `turn_ready(slot)`. Setting `TASK_STATE` alone loses it.
- `pit_ticks` can go up by 100 at once or not at all: compare with `>=`, never `==`. While the
  computer rests (`rest.omg`) ticks and timeouts stand still. What keeps a value of the TSC over
  time uses `cycles_awake()`.
- A call that has to ask a program (FUSE), or that got no memory (`P_SHORT`), is made again as a
  whole. What must not happen twice clears `P_SHORT` first (see `pinned_new`).

Memory
- The kernel lives at `DIRECT_BASE`. What the firmware or a device gives is physical:
  `phys_to_virt` first.
- Pages of a program that shows a file can go away: their addresses are good only while interrupts
  are off (`uvm_there`, `uvm_bring_all`). Who puts a page in looks again with interrupts off first.
- Never the bare instructions: `tables_use` for `__write_cr3`, `address_forget` for `__invlpg`,
  `stack_use` for `tss_set_rsp0`, `vmm_global` for `PTE_G`, and an entry of a page table is the field
  `word` of `Pte` (ARM has another form).
- The pages 0x812 and 0x813 stay empty with UEFI: newer firmware reads them after a restart
  (`firm_claim` in `pmm.omg`).

Files and descriptors (K52)
- `fd_ptr` says 0 for a descriptor that only names a file (`O_PATH`), so a call that does not think
  of them says EBADF, as on Linux. Those that take one ask `fd_any`.
- A file without a name (`O_TMPFILE`) is in the tree among those that are to be removed. It leaves
  that list only after the commit with its name was good (`Ent.nameless`).
- The way that `openat2` allows is in `P_WAYS` during the call. `fs_walk_names` keeps to it on
  disks, `ways_link` and `ways_allow` for `/dev`, `/proc` and `/sys`: a new place that follows a
  link has to ask, too.
- The fields of FAT volumes (`FV_*`) begin where those of all volumes (`V_*`) end. A new one of these
  moves them.

Programs that shut themselves in (Landlock, `land.omg`)
- `P_LAND` of a thread leads to its newest set of rules, and `before` from there to the older ones.
  A set that somebody is under does not change any more; `landlock_restrict_self` makes a copy.
- What is asked is how a file was reached. `fs_found_in` is the directory in which the last
  search found the name; read it before the lock of the filesystem is given back. An open file
  keeps it in `FD_BY`, and `fd_by` says it for one that is opened again by `/proc/N/fd`.
- **A new way to open, make, move or remove a file has to ask**: `land_open` with the descriptor,
  `land_open_made` for what is on no disk, `land_make`, `land_move`, `land_may`. The same goes for
  mounting (`land_may_mount`), for ports of TCP (`land_port`, for the port in the kernel's own copy:
  another thread can change the program's) and for looking into others (`look_allowed` does it).
- Rules name a file by its node. Whoever removes a volume calls `land_volume`, and a filesystem that
  forgets files and numbers them afresh keeps those of `land_next_on`.
- `P_PID` comes again, `P_BORN` never does: what remembers a program over time compares that.

Pieces that begin again (`rseq.omg`)
- `P_RSEQ_SEEN` is how often others had their turn when the kernel wrote there last. Who wants a
  thread to leave its piece makes it -1 and has its processor interrupted.
- What is missing of the program's memory is brought by a fault at address 0: `P_RSEQ_BACK` is where
  it really was. `proc_on_return` and `proc_on_fault` put that back before anything else looks at
  the frame.

What programs have used, and `/proc` (K52)
- `usage.omg` counts for each thread; a program that ends gives its numbers to its parent when that
  waits. A new way to read or write goes through `used_moving`, and one to wait through the counters
  in `mem_sched.omg`, or `/proc/N/io` and `getrusage` are wrong without anybody noticing.
- A text of `/proc` or `/sys` is one branch in `text_write` and one entry in `listed_all`. The format
  is Linux's, to the space. A number that the kernel does not keep is 0 where the format needs one,
  otherwise the line is missing. Nothing is there that is not true: no control groups, no namespaces.
- Who calls `sched_new_pid` gets a number that no program, thread, group or session has.

Terminals
- `pty_key` does one key after the other in the order of Linux's `n_tty.c`, and `pty_show` one byte of
  output. `utty.omg` compares both with Linux, to the byte.
- How a terminal is set has three forms (`termios.omg`). glibc from 2.42 on finds out with `TCGETS2`
  alone whether something is a terminal: a kernel without it gets no prompt and no colours.
- What is with the emulator already (`PTY_OUT_THERE`) stays when somebody types Ctrl+C.

Waiting
- A loop that waits wakes others only when it has news for them. Two that wake each other without any
  keep the processor and the kernel's lock for ever, for the lock goes from one to the other when both
  are in the kernel: that was K62.

Ending a program
- `proc_let_go` takes away everything that still leads to the program: timers, locks of files,
  semaphores, the parent that waits after `vfork`. All three ways to end use it, also the one for a
  program in whose work the kernel itself faulted. What can lead to a program goes in there.

Files of the kernel
- All share one name space, and the compiler does not report two procs of one name in two files: the
  later one counts for both. The suite `os` finds them. A new file goes into `DEFAULT_KERNEL_PARTS` (`build_os.omg`) and the
  table in `tools/os/README.md`. Numbers that several files hand out (`CHAN_*`, `DEV_*`, `FD_*`,
  `P_*`): look for the highest in all of them; after joining two branches look for doubles.
- ARM uses the same files. After any change here run `tests/run.sh os-arm`. What is x86-64 code, or
  touches `CPU_OPS`, needs a proc of the same name in `kernel/arm`, named in `arm/replaced.txt`.
- `__icallN` exists for N = 0 to 6, 8 and 10. `(x & y) == z` needs its parentheses.

## How to test

- `tests/run.sh os` runs parts of the kernel as Linux programs, `os-boot` whole machines, one for
  each part: `OS_BOOT="calls clock" tests/run.sh os-boot` runs only those. `os-processors` needs Bochs.
  Nothing else should run beside them.
- **Compare with Linux.** `tests/os/beside-linux.sh KERNEL FIXTURE...` runs programs of
  `tests/fixtures/os` as root on a Linux kernel and on OMG OS and shows the differences. A new call
  gets a fixture first; Linux says what is right, `NAME.expected` keeps it.
- **Ubuntu's own programs** on both kernels, with the same shell script, and then `diff`: `lsof`,
  `lscpu` or `pmap -X` read more of `/proc` than any fixture. `strace -f` on Linux says which calls
  and files a program asks for. For K52 that was done for 84 programs.
- **stress-ng beside Linux** (K51), one of its 326 stressors after the other, a few seconds each, with 1
  and 2 cores: first whether the computer lives, then what fails here and not there, then the rounds
  in a second. It found a timer that outlived its program, a wait of up to 10 ms for who was woken,
  and most of the missing calls.
- For `os-boot`, use a Linux host where the fixtures can make their system calls. A container's
  seccomp filter can return `EPERM` when `ulocal` asks for an unknown socket family. The host
  may use swap. `uinfo` checks the figures on Linux and expects zero swap on OMG OS.
  On WSL 2 with kernel 6.6.87.2, `uareas` counted 37,040 mappings where the guest
  counted 37,000, and `unotify` reported deletion earlier, without a final
  `close-write`. Both differences remained outside Docker. Check against Linux 6.8.
- In `os`, the tests of filesystems use a guard page after each allocation. Keep the addresses
  of freed pages inaccessible. `fence_drop` in `tests/os/around.omg` maps those pages afresh
  so a long run on Linux does not use up `vm.max_map_count`.
- **Random system calls** found most mistakes: `tests/fixtures/os/ustorm.omg` (SEED ROUNDS), with
  other seeds, on 1 to 4 cores, also while the computer rests (`urests.omg`) and with core files.
  One mistake came once in seventy runs.
- **Slow and halting machines**, as in CI: `QEMU=tests/os/qemu-stops.sh` and `qemu-slow.sh`,
  `tests/os/slow-flush.c` for disks. They fail at once what CI fails rarely.
- A machine that hangs: start QEMU with `-monitor` and `-gdb` on sockets, read the registers of
  each core and look the addresses up in the map (`build_os.omg --map`).
- "BUG: memory at ..." on the serial line is the heap's report of a wrong user, with the callers.
  It fails the part it happens in.
- Counting instructions instead of time: `tests/os/instructions.c`. One GET of Redis took 51,800
  instructions in the kernel, Linux 46,300.
- Neither QEMU nor Bochs keeps page addresses when CR3 is written with bit 63 (PCID), so forgetting
  to forget looks right in both. For changes to `tables_use` or `core_forget`, change Bochs 2.7 to
  keep a copy of its TLBs for each PCID in `MOV_CR3Rq`: two of eight mistakes made on purpose
  showed only there.
- CI's Ubuntu 26.04 has QEMU 10.2 and UEFI firmware of November 2025. Its packages, unpacked into a
  directory, run on older systems with `QEMU=` and `OMG_OS_OVMF=`.

## Known faults and differences

- No checks are known to fail. On a very busy computer a check of time still can. Before
  repeating a run, read what it waited for.
- Not there: io_uring, SCHED_DEADLINE, seccomp filters that ask
  another program, hardware watchdogs, `reboot` as a call
  (programs write to `/proc/sysrq-trigger`).
- `fallocate` sets no blocks aside (ZFS answers the same way), so a disk can still become full while
  a program writes where it has asked for room.
- The third number of `/proc/N/statm` (`SHR` in `top`) is 0, `/proc/diskstats` has the counts of
  partitions as 0, and `F_GETFL` does not show `O_LARGEFILE`, which Linux adds by itself.
- Spectre 1 is open everywhere. AMD's processors before Zen 4 are not protected against Spectre 2
  inside the kernel; that needs help from the compiler.
- A directory that was removed while somebody has it open has no extended attributes any more and
  gets none (`ENOENT`); on Linux it keeps them until the last one closes it. All attributes of one
  file have room for 512 KiB together (`ATTR_ALL_MOST`); ext4 has 4 KiB.
- The installer flushes the disk 501 times, once for each write to `/dev/sdX`.
- A program that an OMG program starts inherits its large stack limit. That is the language's.
- On ARM: no clock without a system call, no USB; see [its page](handheld.md).
- While the computer is awake its clock counts ticks, and while it rests it counts cycles, with the
  pace that was measured at the start. On a virtual machine that loses ticks when a rest begins, or
  whose pace was measured a little wrong, a rest of four seconds can look some 25 ms shorter than
  `wake 4` asked for. This was read from the code and not shown.

## What a crash leaves behind (K49)

- The kernel writes its log to a fixed place in memory; after a restart the next one shows it in
  `/sys/fs/pstore` under Linux's names. A panic starts again after `/proc/sys/kernel/panic` seconds.
- `tools/crash/crash.omg` (`omg-crash`, `show N`, `read FILE`) makes reports in `/var/log/crash`:
  `DATE-kernel.txt`, `DATE-hang.txt`, `DATE-UID-NAME.PID.txt`. They begin with `When:`, `Why:` and
  `Program:`. A `.part` holds the data needed to make a program's report.
  The service renames `.txt.new` to `.txt` when the report is ready.
  For a program that changed user, the report may belong to root alone.
- The [desktop shell](desktop-and-commands.md) checks for new reports
  and offers to open the current user's in Logs (G46). Linux executables
  from `omg --build` carry proc names in `.symtab` unless stripped.
- K56. Expand the arguments of a `core_pattern` pipe before
  `dump_as_root`. Otherwise `%u` and `%g` are both 0 even for ordinary
  programs. Switch only around `dump_start`. The service uses `%d`
  separately to keep protected reports for root. In `os-system` the
  program [stopped](../../tests/crash/README.md) runs as Ada. Check the
  report passed to Logs, its permissions and who can read it.

## How deeply the processor sleeps (K48)

- `tools/power/processor.omg` finds the depths in the firmware's tables and `kernel/idle.omg` uses
  them ([decision 58](../adr/0058-how-deeply-a-processor-sleeps.md), [how it is set and
  measured](../../tools/power/README.md#the-processor)). **No real processor has done it.**
- What to ask for from the laptop: `admin omg-power compare` with the cable out, eight minutes. Or
  the report of a stick: `6-LIFE.TXT` has a line `processor:` a minute. "asleep 90 % (C10 80 %)" and
  fewer watts than with `idle = "hlt"` is what it is for. If the package line of `/proc/idle` stays at
  C2 or C3 while the cores are at C10, something else keeps the chip awake: a device whose link does
  not sleep, or the screen.
- "the computer stood still 2 times" in `power.log` means that this computer does not come back from
  it. Then try `idle=6`, `idle=1` on the kernel's command line of a stick, to find the depth.
- To try the kernel's half: build `tests/fixtures/os/idle_cpu.c` into a QEMU (its top says how) and
  start with `-cpu max` and the option `idle=any`. Without that QEMU, `idle=any` alone runs MWAIT as
  HLT, which is what the part `acpi` of `os-boot` does.
- The code for this is x86-64. `kernel/arm` joins the file as well, finds no such processor and
  stays at HLT; names in it must not be those of `kernel/arm/heat.omg`.

## How bright the screen is (K48)

- `tools/power/light.omg` sets it by the registers of Intel's graphics or by the tables, and hears
  the keys ([how](../../tools/power/README.md#the-light-of-the-screen)). **No real screen has done
  it.**
- What to look for in the laptop's report: in `power.log` a line `the light of the screen: 48000 of
  96000, board A082`. The second number is how long the wave is. "nobody knows the board" or "and
  it is off" says why there is no sun in the bar. When the sun is there and the screen does not
  change, it is told over its data line (AUX), and Linux's `intel_dp_aux_backlight.c` says how.
- When the sun works and the notebook's keys do not: `omg-power` hears them as the event of a
  display, 0x86 and 0x87. The tables of the first laptop send it only when their `DID1` is 0x400,
  which comes from the list in the OpRegion that `tell_displays` fills.

## What comes next, in this order

1. On [the first laptop](disks-and-devices.md#the-first-laptop), which runs it: the last words and
   sleep.
2. fio and pgbench beside Linux. stress-ng is done (K51). fio 3.36 runs on OMG OS and all ten jobs
   that were tried end without an error (reading and writing in order and at random, `fsync`, `mmap`,
   four at once, `posixaio`). Nothing has been compared with Linux yet.
3. Calls that are missing (K52). Next: io_uring, filters that ask another program
   (`SECCOMP_RET_USER_NOTIF`). Landlock is there as on Linux 6.8 (version 4), without what newer ones
   have: `ioctl` for devices, signals and sockets with abstract names, and a log of what was refused.
   No program of OMG OS uses it yet; those that read what strangers made could. Then `clone` with `CLONE_VM` alone, and
   `/proc/N/pagemap`. Hardly anybody asks for 153 to 156, 163, 167, 168, 171, 216, 236 to 239, 308
   and 451. Known small differences: `KCMP_EPOLL_TFD` and `syslog` 6 to 8 say that they are not
   there, `RENAME_WHITEOUT` is refused, disks that programs look after (FUSE), FAT and exFAT have no
   `O_TMPFILE`, no `RENAME_EXCHANGE` and no numbers for `open_by_handle_at`, and a pipe or a socket
   without a name cannot be had by its link in `/proc/N/fd` with `O_PATH`.
4. `(deleted)` in `/proc/N/exe` and `cwd`; a core file for those who set `ulimit -c` while
   `omg-crash` is the reader; a help page for `omg-crash`.
5. K48: what [the first laptop](disks-and-devices.md#the-first-laptop) says about the deeper idle
   states, the processor's speed and the brightness (below).
6. Storms with `pti=on` on several cores, and one with core files, as parts of `os-boot`.
