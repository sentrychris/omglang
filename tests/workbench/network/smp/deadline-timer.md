# Notes for a deadline timer in OMG OS (from the network thread, 2026-12-25)

About the state in `smp.bundle` (branch `smp`, 35121fcf: K8 on top of claude/os-all 87396e50). Read there, not run: nothing of this is written yet.

## How it works now

- `sched_wait` never halts. It sets `TASK_WAKE`, `TASK_CHAN` and `TASK_SLEEPING`, then `__yield()` (int 32), which ends in `sched_on_tick(frame, 1)`. Who halts is the idle task of each core (`sched_idle`, slot `TASK_IDLE_SLOT + core`), with interrupts on, after looking for 50 us (`core_look`).
- Any interrupt ends the `hlt`, but the core goes straight back to it unless the handler returns another frame. So the timer's handler has to end in `sched_on_tick(frame, 1)`. No IPI is needed on the core that takes the interrupt. For further tasks that are due, `core_share(n)` wakes other idle cores.
- Nobody knows the earliest deadline. But `sched_on_tick` goes over all slots each time to find sleepers whose time is up, and everybody who goes to sleep passes through it. That loop is the one place that is needed: take the minimum there and arm the timer at the end of the proc. Nothing on wake: an interrupt that finds nobody due costs little, and then returns `frame_ptr` unchanged.

## Advice

1. A new field `TASK_WAKE_AT` in TSC cycles next to `TASK_WAKE` in ticks, and a new `sched_wait_until(chan, tsc)`. Leave `sched_wait(chan, ticks)` as it is. It has about 80 callers, and most are daemons and time limits for which 10 ms is right. Only what a program asks for in time should arm the timer: nanosleep (`sleep_ticks`), poll, select, epoll, futex, interval timers. `sleep_ticks` compares `pit_ticks` and reports what is left in ticks, so it has to change too.
2. A vector of its own, not 32. Vector 32 is the tick and every `__yield()`, told apart by the in-service bit (`lapic_take_tick`). For example 0xF1, next to `VEC_CORE` 0xF0. EOI to the local APIC.
3. The handler must not go through the tick path. `force_switch = 0` counts processor time and the quantum. Use 1, and set `sched_prefer` to the first one that is due. Return early when nobody is due, or a running program loses its turn for nothing.
4. The timer belongs to a core. Arm the one of the core that is in `sched_on_tick`, and only if the deadline is sooner than the one that is armed anywhere (one global, under the kernel lock). The TSCs of cores in use differ by at most 1,000 cycles (`core_compare_clocks`), so TSC deadlines are good everywhere.
5. `lapic_ticks == 1` (no 8254): the timer is periodic and belongs to the tick on core 0. It cannot do both. First version: do not arm on core 0 there, and say so in the README. The other cores' timers are free. Later: one-shot always, with the time of the next tick kept in absolute TSC so that the clock does not drift.
6. The rate of the timer is measured in `lapic_clock_start`, only on machines without an 8254. Split that out. `lapic_init` runs only when somebody needs it (MSI, cores), so call it and live without it if it returns 0. Do not count on TSC-deadline mode; ask CPUID.
7. A deadline that has passed when it is armed: count at least 1. A count of 0 switches the timer off.
8. The handler runs with the kernel lock (taken on the way in). Do not `__sti()` in it.
9. Tests: `W=... tests/run.sh os-boot` with one core and with `-smp 4`; part `cores`. For races: yield after every `hal_irq_restore`. On a busy host without KVM no test can ask for 1 ms: compare many sleeps with their sum, or take the fastest of several tries.

## Order

K8 changes `sched_on_tick`, `sched_wait`, `sched_wake` and all of the core code, and goes in right after pull request 149, before os-faster-files. So write this on top of `smp`, or it has to be written twice.
