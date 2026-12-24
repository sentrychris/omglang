# Benchmarks

How long the toolchain takes, and how fast the programs it builds are.
There are two runners:

- **`run.sh`** prints a page of Markdown about one version: small loops
  that each exercise one thing (`micro.omg`) on every back end, the
  toolchain, and OMG OS. It takes about 40 seconds. A page can be kept
  in [`results/`](results/).
- **`run.omg`** runs whole programs, and compares one toolchain with
  another. It is what shows that a change made something faster.

Both need only `bin/omg` and a shell; a C compiler, `node` and QEMU
widen what they cover. Both check the answers of what they run, and fail
on a wrong one.

```sh
benchmarks/run.sh                 # everything
benchmarks/run.sh lang            # one part: lang, toolchain or os

bin/omg benchmarks/run.omg                       # everything, about 2 minutes
bin/omg benchmarks/run.omg compile               # only the compile group
bin/omg benchmarks/run.omg runtime               # only the programs
bin/omg benchmarks/run.omg dicts json --ways x64 # two programs, built
bin/omg benchmarks/run.omg --runs 1              # quick look, noisy
```

## Comparing two toolchains

Keep a copy of the `bin/` you started
from (all of it: `omg` reads its runtime files from beside itself),
rebuild, and compare:

```sh
cp -r bin /tmp/before
scripts/build.sh
bin/omg benchmarks/run.omg --against /tmp/before/omg --ways x64
```

The two take turns, run by run, so a machine that slows down slows both
of them. `speedup` is the other toolchain's best time over this one's:
above 1 is faster. On an idle machine the best of five repeats to within
about 3%; run a smaller difference again before believing it.

## What `run.omg` measures

**compile**: one `omg` command on the toolchain's own source (about
40,000 lines), or on a one-line program for `hello-build`, which is
nearly all the cost of compiling the x86-64 runtime. `output` is the
size of the file written.

**runtime**: the programs in [`runtime/`](runtime/), one per thing a
program spends its time on:

| Program | What it leans on |
| ------- | ---------------- |
| `calls` | calling procs |
| `ints` | Int arithmetic in a loop |
| `sieve` | byte-list loads and stores |
| `matmul` | nested lists of Floats |
| `nbody` | Float arithmetic on dict fields |
| `dicts` | string keys: insert, look up, delete |
| `strings` | building, joining, splitting, scanning text |
| `sort` | calling a closure (`std/list`) |
| `objects` | class instances and virtual calls |
| `trees` | allocating and freeing small lists |
| `json` | a mixed library workload (`std/json`) |
| `sha256` | bit operations (`std/crypto`) |
| `errors` | raising and catching |

Each runs four ways: built to machine code (`x64`), through C (`c`), as
JavaScript (`js`) and on the VM (`vm`). The sizes in
[`runtime/sizes.json`](runtime/sizes.json) differ per way, because the
VM is some two orders of magnitude slower than a built program. So
compare `vm` with `vm`, not with `x64`.

Every run's answer is checked against `sizes.json`; a wrong one fails
the benchmark. `peak memory` is the kernel's high-water mark for the
process (Linux only).

## Adding one

A program in `runtime/` that imports `../lib/bench.omg`, does work
proportional to `bench.size(default)` and calls `bench.finish(answer)`,
and a line in `sizes.json`. Aim for 0.2 to 0.5 seconds each way.
`tests/run.sh bench` runs every program once at the VM's size.

## Results

One file for each run worth keeping, in [`results/`](results/), named
for its date and machine. Compare only runs from the same machine, and
quote both files when claiming that something got faster. Ratios from
`run.omg --against` carry over to other machines roughly; times do not.

| Run | Why it was kept |
| --- | --------------- |
| [2026-12-24, cloud Linux](results/2026-12-24-cloud-linux.md) | The baseline from the first audit, at `ab3afbc` |

## Not measured yet

Context switches, scheduler latency, file and disk throughput, frame
times on the desktop, memory use over time, and anything on real
hardware. [BACKLOG.md](../BACKLOG.md) has the items.
