# The same programs on every system

2026-12-29. OMG's machine code was made on Linux for x86-64. How well does
it do on the other systems? Two sets of programs ran on GitHub's machines
for Linux, Windows and macOS: [`languages.omg`](../../benchmarks/README.md#beside-other-languages)
for what the processor does, and [`benchmarks/systems`](../../benchmarks/systems/system.omg)
for what a program asks the system for. The second is there in Python too,
so that a slow computer is told from a slow runtime.

## What a program asks the system for

Microseconds for one of each, OMG and Python 3, the middle of three runs
(Windows on x86-64: the better of two, and after the repairs below).

| | Linux x86-64 | | Linux ARM | | Windows x86-64 | | Windows ARM | | macOS Intel | |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| | OMG | Python | OMG | Python | OMG | Python | OMG | Python | OMG | Python |
| write a small file | 12.0 | 12.0 | 14.0 | 14.2 | 94 | 100 | 64 | 67 | 477 | 1020 |
| read a small file | 2.6 | 2.5 | 3.8 | 3.7 | 20 | 22 | 15.8 | 24 | 28 | 31 |
| ask about a file | 1.1 | 0.98 | 1.6 | 1.6 | 5.3 | 5.2 | 18.2 | 5.0 | 4.8 | 10.6 |
| list a folder, per name | 0.31 | 0.17 | 0.31 | 0.26 | 0.29 | 0.25 | 0.31 | 0.33 | 2.1 | 2.4 |
| rename a file | 11.9 | 11.6 | 12.0 | 12.0 | 57 | 52 | 76 | 70 | 214 | 216 |
| remove a file | 4.2 | 4.2 | 7.1 | 7.5 | 64 | 61 | 43 | 49 | 189 | 173 |
| write 1 MiB | 194 | 195 | 182 | 177 | 280 | 293 | 312 | 331 | 8477 | 2241 |
| read 1 MiB | 99 | 100 | 87 | 88 | 144 | 147 | 161 | 171 | 630 | 188 |
| a line of output to a file | 0.32 | 0.37 | 0.60 | 0.66 | 1.5 | 1.6 | 1.6 | 1.7 | 6.2 | 9.2 |
| start a program and wait for it | 180 | 143 | 372 | 333 | 5769 | 5953 | 10582 | 10775 | 5466 | 10249 |
| connect, and close | 14.0 | 25 | 22 | 34 | 144 | 212 | 385 | 471 | 235 | 400 |
| a word there and back | 3.6 | 3.8 | 5.4 | 6.0 | 8.6 | 9.3 | 16.5 | 25 | 280 | 271 |
| read the clock | 0.15 | 0.05 | 0.24 | 0.08 | 0.04 | 0.06 | 0.04 | 0.08 | 0.10 | 0.28 |
| sleep for 1 ms | 1063 | 1064 | 1055 | 1055 | 1513 | 1525 | 15766 | 1520 | 1480 | 1774 |
| sleep for 16 ms | 16096 | 16112 | 16117 | 16093 | 16227 | 16272 | 30699 | 16187 | 38092 | 34911 |

What stood out, and what became of it:

- **A sleep of 1 ms took 11 to 16 ms on Windows.** `Sleep`, `WSAPoll` and
  the clock `GetTickCount64` count in steps of 15.6 ms. OMG waits with a
  timer of high resolution now, and shortens the steps while it waits for
  sockets. The figures of Windows on x86-64 are from after that, those of
  Windows on ARM from before; it is the same code.
- **Asking about a file took 19 µs on Windows.** OMG opened it and asked
  three times. Windows 11 24H2 and Server 2025 have one call for all of it.
  Again the figure of Windows on ARM is from before.
- **Reading the clock on Linux was a system call.** C and Python read it
  from a page that Linux gives each program (vDSO). So does OMG now: on the
  machine where this was written, 366 ns became 29. The table has the figures
  from before.
- **Writing a large file on macOS** took OMG two to five times as long as
  Python in each of three runs. The machine was busy with something else, as
  the other figures show, and nobody has looked into it yet.

## What the processor does

The mean of twelve or thirteen programs in C and in Go, where OMG is 1:

| | C | Go |
| --- | ---: | ---: |
| Linux x86-64 | 0.39 | 0.50 |
| Linux ARM | 0.35 | 0.45 |
| Windows x86-64 | 0.63 | 0.65 |
| Windows ARM | 0.98 | 0.72 |
| macOS Intel | 0.49 | |

OMG's own code is the same on all of them but for the way it calls the
system. On Windows C and Go lose more than OMG does. On Windows on ARM the
C compiler of GitHub's machine makes programs for x86-64, which Windows
translates, so that 0.98 says little about C. There was no Go on the Mac.

What this does not say: how it is on a computer that somebody sits at. All
of these are virtual machines that others use at the same time, and the Mac
was the noisiest. Macs with Apple's own processors were not measured.
