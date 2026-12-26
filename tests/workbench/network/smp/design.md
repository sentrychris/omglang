# K8, more than one core: how

For the kernel thread. The decision is in several-cores.md, a draft of the
decision record; this is what I intend to do in the code. It builds on your
os-next (UEFI, lapic.omg).

## The lock

- `klock`: one word. `klock_take()` tries `xchg` and reads with `pause` in
  between; `klock_drop()` is a store. No queue: under a hypervisor a queue
  stands still while the next one in it is not running. I will measure the
  longest wait.
- `hal_irq_save`: read the flags, `cli`, and take it if interrupts were on.
  `hal_irq_restore`: if they were on, drop it and `sti`.
- New: `hal_irq_off()` (cli, take) and `hal_irq_on()` (drop, sti). They replace
  the bare `__cli`/`__sti` in proc.omg, syscall.omg, main.omg, mem_sched.omg.
- Interrupts and exceptions take it on the way in if the frame they
  interrupted has interrupts on. Otherwise this core has it already. A system
  call does not take it on the way in, only before `proc_on_return`.
- On the way out it is dropped if the frame that is returned to has interrupts
  on. **This must come after the switch to that frame's stack.** Before it, the
  core still stands on the stack of the task it leaves, which another core could
  be starting. So `isr_common` gets a replacement in the CPU_OPS page: the same
  pushes and pops, and between `mov rsp, rax` and the pops the test and the
  store. The IDT gets stubs of my own that jump there, and so does SYSCALL.
- `sched_wait` needs no change: it yields with the lock, the next task goes on
  with it or drops it, and whichever core resumes the sleeper has it then.

## Who am I

- No GS. SYSCALL needs a stack before any register is free, so each core gets
  its own copy of the SYSCALL stub with the addresses of its own TSS and its
  own word for the user's rsp. LSTAR is per core anyway.
- The current task comes from the stack: `(rsp - KSTACK_BASE) / KSTACK_STRIDE`
  is the slot, and the boot stack is slot 0. That is right at any moment, even
  when the task moves to another core between two instructions. `sched_cur`
  becomes `sched_self()`. `proc_on_return(frame)` takes the task from the
  address of the frame.
- The core's own number, with interrupts off: from `str` (each core has its own
  TSS). A row per core: APIC id, current slot, quantum, counters.

## Scheduler

- TASK_MAX slots as now, and behind them one idle slot per core (16 at most).
  Slot 63 becomes an ordinary one.
- `sched_on_tick` skips tasks that another core runs (they are RUNNING, so it
  does already). `sched_quantum` is per core. `sched_prefer` and `sched_in_irq`
  can stay, because a device interrupt has the lock from beginning to end.
- `sched_reap` must not free a slot that some core still stands on: it asks the
  rows of all cores instead of `sched_cur`.
- `sched_kill` of a kernel task that runs on another core: today a task that is
  not the current one stands still, so its locks can be taken away. Then it
  does not. It gets a mark, its core gets an interrupt, and `sched_on_tick`
  there ends it and releases its locks. The same way for `net_doomed`.
- `sched_wake` and a core that leaves a ready task behind send an interrupt to
  one idle core.
- The first core passes its tick on to cores that are not idle.
- Vector 32 on the other cores is always a yield: the PIC would answer for the
  first core.

## Memory

- Nothing in the kernel's half is ever unmapped or made read-only after boot
  (I looked at vmm_map, kstack_get, as_*). So there is no TLB shootdown. If you
  plan something that does it, tell me and I write one: a core that waits for
  the lock would have to look for such requests, or two cores wait for ever.
- `as_fork`, `as_own_page` and `as_unmap` only touch the space of the program
  that runs them, and leaving a program reloads CR3. A program that moves to
  another core loads CR3 there.

## Starting a core

- INIT and two SIPIs through lapic.omg, ids from acpi.omg. 16-bit code in a page
  below 1 MiB (I would take 0x2C000), CR3 = BOOT_PML4, long mode, and from the
  CPU_OPS page on the kernel's own tables. The UEFI loader must keep 0x20000 to
  0x25FFF and that page free: I ask that thread.
- Each core: GDT with one TSS entry per core, IDT, PAT, EFER, CR0, CR4, SYSCALL
  registers, three stacks for NMI, double fault and machine check.
- Panic: an NMI stops the others.

## Order

1. The lock, `sched_self`, `hal_irq_on/off`, per-core rows, on one core. All
   tests must pass, and the lock checks that its owner is right.
2. Starting the others, idle, IPIs. Tests with `-smp 4`.
3. Counters and measurements. Then what they show; my guess is that filling
   pages in page faults (lock held for 4 KiB of zeros or a copy) comes first.

What did I miss? What do you want done differently?
