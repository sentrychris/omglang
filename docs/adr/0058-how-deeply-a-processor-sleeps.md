# 58. How deeply a processor sleeps: a program says what there is, and the kernel chooses

Accepted, December 2026.

## Context

The first laptop lost 6% of its battery in eight minutes in which it did next to nothing. A core
with nothing to do executed `hlt`, which stops it and leaves the power on. Processors have deeper
sleeps, in which cores and in the end most of the chip are without power. Which ones a computer
has, how long it needs to come back and the numbers for them stand in the tables of the firmware
(`_CST`), often in a part that is loaded only when the system has said what it understands (`_OSC`,
`_PDC`). In this system a program runs these tables, `omg-power`, and not the kernel
([decision 34](0034-sleep.md)).

A mistake here does not end a program. It stops the computer, and leaves nothing to read.

## Decision

**The program finds the depths, and the kernel chooses among them.** `omg-power` writes them to
`/dev/acpi`, each with its number for MWAIT, the time to come back and how long a sleep must last to
be worth it. The choice is made some thousand times a second, by what the core's timer says and how
long the last sleeps were. Until the program has spoken, and when it finds nothing, it is `hlt`.

**Only what the processor confirms.** The kernel leaves out depths that CPUID does not have. It
uses none on a processor that does not say that its timer and its clock go on in all of them.

**It can go wrong, so it is tried.** Before the first deep sleep after a start, a file says so on the
disk. It is deleted after two minutes, or when the computer is switched off properly. Found twice in
a row, it means that this computer does not come back: then the processor sleeps only lightly, until
somebody wants it otherwise or the system is another one.

**The processor chooses its speed itself**, if it can (HWP). The kernel passes on one number, how much
power counts against speed. `omg-power` takes a different one on the battery than at the mains.

**Both can be switched off** in `/etc/power.toml`, and on the kernel's command line. And **both can be
measured**: `/proc/idle` has the times, the speed, the heat and the energy, and `omg-power compare` goes
back and forth between with and without.

## Why not something else

- **A table of processors in the kernel**, as Linux's `intel_idle` has. It would need no other
  program. But it is a list of numbers for each model that somebody has to measure, and no other
  model than one could be tried here. The tables were written by those who built the computer.
- **The program chooses each time.** A core that sleeps cannot ask anybody.
- **The kernel chooses the speed**, by how busy each core was. The processor does that a thousand
  times a second by itself and knows more. Older ones without HWP keep the speed of the firmware.
- **On by a setting only.** Then hardly anybody would have it, and nobody would hear whether it works.

## Consequences

- No real processor has done any of this yet. It was tried with one for QEMU that is made up from
  Intel's manual ([`idle_cpu.c`](../../tests/fixtures/os/idle_cpu.c)), and it can only show that the kernel asks for
  the right thing. Whether a battery lasts longer, only a laptop can show.
- Coming back takes up to a millisecond on such a processor. Something that waits for an interrupt
  can take that much longer. The kernel goes less deep when the last sleeps were short.
- Nobody waits for the answer of a core that sleeps: `core_forget` asks only cores that run the
  program whose memory changes. Whoever adds something that asks all cores has to think of this.
- What a processor with two threads for each core has in its buffers has to be emptied before one
  of them sleeps, where the processor needs that (`guess_sleeps`).
- Energy says something about what others compute, so only root sees it.
