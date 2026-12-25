# OMG OS performance and stability

Raw-mode OMG programs, so the same static ELF runs on OMG OS and on Linux and the
numbers are the kernel's, not a language runtime's.

- `osbench.omg` — a microbenchmark: a bare system call (getpid), making and
  reaping a process (fork+exit), starting a program (fork+exec), a round trip
  through a pipe between two processes (two context switches), how much longer
  than asked a 1 ms sleep takes (scheduler/timer granularity), and disk
  write/read throughput.
- `netbench.omg` — loopback TCP throughput (a client sends to a server over
  127.0.0.1), which measures the kernel's TCP/IP path rather than a wire.
- `stress.omg` — a long mixed load for leaks and hangs: thousands of cycles of
  fork+exit, a child that maps and frees a megabyte, a file created/written/
  removed, and a pipe opened and closed. Read the kernel heap with `mem` before
  and after; it should come back to where it was.

## Running

`benchmarks/os/perf.sh` builds the programs, runs them inside OMG OS in QEMU
(no KVM) and on the host Linux, reads idle memory with `mem`, and prints a table.

The two columns are NOT the same machine: OMG OS is emulated (QEMU, TCG), Linux
is the host, native. Read the OMG OS column on its own and the Linux column as a
rough ceiling, not a head-to-head — a same-QEMU Linux needs a kernel image this
environment does not have. OMG OS numbers are one run under emulation and carry
real variance; the findings that matter (the sleep granularity, the IDE write
path) are large enough to survive it.

For the stress run, boot an image with `stress` on it, type `mem`, `stress`,
`mem`, and compare the Kernel Heap line.
