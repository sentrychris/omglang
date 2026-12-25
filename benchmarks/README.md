# Benchmarks

`benchmarks/run.sh` measures the language on every back end, the
toolchain, and OMG OS, and prints a page of Markdown. It takes about 40
seconds and needs nothing beyond `bin/omg`; a C compiler, `node` and
QEMU widen what it covers.

```sh
benchmarks/run.sh                 # everything
benchmarks/run.sh lang            # one part: lang, toolchain or os
```

`micro.omg` is the program behind the language figures. Each section
prints a checksum that depends on all of its work, and `run.sh` fails if
two back ends disagree on one.

## Results

One file for each run worth keeping, in [`results/`](results/), named
for its date and machine. Compare only runs from the same machine, and
quote both files when claiming that something got faster.

| Run | Why it was kept |
| --- | --------------- |
| [2026-12-24, cloud Linux](results/2026-12-24-cloud-linux.md) | The baseline from the first audit, at `ab3afbc` |

## Not measured yet

Context switches, scheduler latency, file and disk throughput, frame
times on the desktop, memory use over time, and anything on real
hardware. [BACKLOG.md](../BACKLOG.md) has the items.
