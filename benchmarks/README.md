# Benchmarks

How long the toolchain takes, and how fast the programs it builds are.
There are four runners:

- **`run.sh`** prints a page of Markdown about one version: small loops
  that each exercise one thing (`micro.omg`) on every back end, the
  toolchain, and OMG OS. It takes about 40 seconds. A page can be kept
  in [`results/`](results/).
- **`run.omg`** runs whole programs, and compares one toolchain with
  another. It is what shows that a change made something faster.
- **`languages.omg`** runs the same programs in OMG and in seven other
  languages.
- **`servers.omg`** asks the same small server in OMG and in four other
  languages, with up to 10,000 connections at once.

The first two need only `bin/omg` and a shell; a C compiler, `node` and QEMU
widen what they cover. All check the answers of what they run, and fail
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
about 3%; run a smaller difference again before believing it. On a
machine that does other things as well, one in twenty is off by a tenth.

`--moved 10` ends the page with a list of what differs by more than 10%:

```text
Moved by more than 10%:
faster      dicts x64       579 ms, was 1959 (-70%)
```

A time that differs by less than half is measured again, with twice the
runs, and is listed only if it moved the same way both times. What the
other toolchain cannot run, because it is older than a feature, is left
out and is not a failure.

### On a pull request

The Speed workflow ([`speed.yml`](../.github/workflows/speed.yml)) does
this for every pull request that changes `bin/` or `benchmarks/`, with
the toolchain on `main` as the other one. What got slower or larger shows
up as a warning on the pull request, the whole page is in the summary of
the run. It fails only on a wrong answer, never on a time. Read it before
you merge, and say in the description why a warning is worth it.

## Beside other languages

```sh
bin/omg benchmarks/languages.omg                      # everything, 11 minutes
bin/omg benchmarks/languages.omg --runs 1             # quick look, 2 minutes
bin/omg benchmarks/languages.omg sort --languages c,go
bin/omg benchmarks/languages.omg --save numbers.json  # a record for each number
```

[`languages/`](languages/) has the programs of `runtime/` again in C,
Rust, Go, Java, JavaScript (Node), Python and Ruby: the same way of
doing it, the same answer, written the way somebody who knows the
language would and not tuned for the clock. A language that is not
installed is left out. The page has four things: the time of each program (the
best of its runs, which take turns), the most memory it held, how long a
program takes that only says hello, and how large it is.

What to know before quoting a number:

- `sha256` is written out in every language. The libraries of most have
  it in assembly, and this is about the language. `json_text` is the
  opposite: the library that comes with the language, which is written
  in C or C++ for Node, Python and Ruby and in OMG for OMG. C, Rust and Java
  come with none.
- C and Rust do not notice when a whole number becomes too large, as
  they are built here. Go, Java and JavaScript do not notice either. OMG
  raises an error, Python and Ruby go on with larger numbers.
- In C and Rust memory is given back by hand or by rules of the
  compiler, and `errors` hands an error back as a value there and in Go.
- Node, Java and Go use other processors of the machine to collect
  what is no longer needed. The time is the time on the clock, so that
  help is not visible in it.
- Java takes memory from the system by the size of the machine, long
  before a program needs it.
- The size is that of the file somebody would be given. Python, Ruby,
  Node and Java need their interpreter besides, C the library of the
  system.

The options for each compiler are those for a release, in the table
`LANGUAGES` of `languages.omg`. Another language is one more line
there, a file for each program and one for what they share (`bench.*`).

## On every system

[`systems/system.omg`](systems/system.omg) measures what a program asks the
system for: small files, large ones, folders, output, programs that it starts,
connections, the clock and short sleeps. `system.py` does the same in Python,
so that a slow computer is told from a slow runtime.

```sh
bin/omg --build benchmarks/systems/system.omg system
./system                                          # nanoseconds for one of each
python3 benchmarks/systems/system.py . ./system
```

What it said on Linux, Windows and macOS on 2026-12-29 is in
[a note](../docs/engineering/2026-12-29-the-same-programs-everywhere.md).

## Servers, and several processors

```sh
bin/omg benchmarks/servers.omg                     # everything, about 3 minutes
bin/omg benchmarks/servers.omg -c 100 -s 2 -n 1    # quick look
bin/omg benchmarks/servers.omg --processors 2      # the server gets two of them
```

On Linux, with [`wrk`](https://github.com/wg/wrk) installed. [`servers/`](servers/) has two programs in OMG, Go,
JavaScript (Node), Python and Erlang.

`hello` answers each request with the same 13 letters: with tasks in OMG (`std/tasks`), goroutines, processes of
Erlang, `asyncio`, and callbacks in Node, which are faster there than `async`. So the figures are about waiting for
many connections, not about what a web server does with a request. The server has the first processor for itself
and `wrk` the others. With `--processors 2` there are two copies of it in OMG, Node and Python, while Go and Erlang use both by
themselves. The memory is what the server and its copies have for themselves just before the end, with
the tables of the system for it; what copies share counts once.

`primes` divides 200 pieces of work, once on one processor and once on all: `workers.map` in OMG, goroutines, worker
threads, a pool of processes, processes of Erlang.

What to know before quoting a number: client and server are on one machine, so with one processor for the
server and three for `wrk`, 10,000 connections say as much about the system's TCP as about the language. A machine
that does other things as well moves these figures more than those of the other runners.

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
| `words` | counting and grouping with `??`, defaults for options |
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

## Pictures on the desktop

[`desktop/run.sh`](desktop/run.sh) counts how many whole pictures a program
can show in a second, in a window as large as a screen of 1920x1080 and of
3840x2160. The window server writes them into a file in memory in place of
a graphics card. `SIZES="1280x720" WAYS=drawn` chooses. With
`FILM=holiday.mp4` it plays that film in the film player on all of such a
screen, and says how many of its pictures were shown. The last results are in
[an engineering note](../docs/engineering/2026-12-29-pictures-to-the-screen.md).

## Adding one

A program in `runtime/` that imports `../lib/bench.omg`, does work
proportional to `bench.size(default)` and calls `bench.finish(answer)`,
and a line in `sizes.json`; and the same in the other languages, with a
line in `languages/programs.json`. Aim for 0.2 to 0.5 seconds each way.
`tests/run.sh bench` runs every program once at the VM's size.

## Results

One file for each run worth keeping, in [`results/`](results/), named
for its date and machine. Compare only runs from the same machine, and
quote both files when claiming that something got faster. Ratios from
`run.omg --against` carry over to other machines roughly; times do not.

| Run | Why it was kept |
| --- | --------------- |
| [2026-12-24, cloud Linux](results/2026-12-24-cloud-linux.md) | The baseline from the first audit, at `ab3afbc` |
| [2026-12-29, beside other languages](results/2026-12-29-languages.md) | The first comparison with C, Rust, Go, Java, Node, Python and Ruby |

## Not measured yet

Context switches, scheduler latency, file and disk throughput, frame
times on the desktop, memory use over time, and anything on real
hardware. [BACKLOG.md](../BACKLOG.md) has the items.
