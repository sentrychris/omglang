# The fuzzer

Looks for programs that the toolchain gets wrong, by making them up.
Written in OMG, and run by `tests/fuzz.sh` for a short while with fixed
seeds. By hand it can go on for as long as you like:

```sh
bin/omg --build tests/fuzz/fuzz.omg /tmp/fuzz

# random programs, every way, for ten minutes from a random seed
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --shrink
# the same without C, which is ten times slower than the others together
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --ways vm,built,js,check,fmt
# only loops that compute with lists and byte lists, 20 procs of them a program
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --loops 20
# only programs in which the kinds of all values can be known
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --sure 1
# only procs that take several fields of a dict in a row
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --fields 4
# only classes whose fields have types
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --typed 3
# only coroutines, which generators and tasks are made of
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --coroutines 1
# only files that import each other from everywhere
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --imports 4
# only small procs that call each other
/tmp/fuzz programs --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --small 1
# only tasks: groups, channels, locks, time limits. A program of its own, without the reference
bin/omg tests/fuzz/tasks.omg bin/omg /tmp/tasks $RANDOM 1000 --vm --js
# damaged programs, for ten minutes
/tmp/fuzz syntax tests/conformance/*.omg std/*.omg tools/*/*.omg \
    --seed $RANDOM$RANDOM --count 1000000 --seconds 600
# all of these kinds in turn for eight hours, and counted for each omg: before a release
tests/fuzz/long.sh 480
```

`long.sh` keeps count in `/tmp/omg-fuzz-long`, over as many runs as you like, and two of
them can go on at once. One core does about 4,000 programs in an hour.

Run it from the repository's root. `/tmp/fuzz` on its own lists the
options. To use more cores, start it several times with different `--seed`
and `--dir`.

## What it checks

**Random programs** (`fuzz programs`). `generate.omg` writes a program
as a syntax tree and `print.omg` turns it into text, with a random
layout. One in three is several files that import each other, with the
same names in use in all of them. Many have a *maze* as well: a proc that
only declares, hides, reads and writes two names, in all kinds of blocks.
And there are names of the top level that are a variable, a proc and an import
one after the other.
Others have procs from `loops.omg`, which compute with what is in lists and
byte lists. They are for the guesses that machine code makes about such
loops, so they are also called with what nobody would guess. Some of them work
as interpreters do: the next place comes from a list at this one, and the list
from a list of lists, and a tree of tests says what to do with a number. After a change
to how loops are compiled, run programs of nothing else (`--loops 20`): in
mixed programs a mistake there is found far less often.
`sure.omg` writes programs of a third sort (`--sure 1`; a larger number makes
longer ones). In a random program almost any variable may hold almost
anything, so what the compiler does where it is certain of a kind, of a list's
length or of a constant (`src/backends/kinds.omg`) hardly happens there. These
are written the way people write: numbers stay numbers, lists at the top are
filled and never grow, rows of tests compare one variable with numbers, and
bytes are put together into words. Here and there one thing is different.
`fields.omg` writes a fourth sort (`--fields 4`): procs that take several fields of
the same dict one after the other, which machine code looks up together, while
others take fields away or put something of another kind there.
`typed.omg` writes a fifth sort (`--typed 3`): classes whose fields have types, and procs
that store into fields with the same names in all the ways there are, of objects of
several classes and of plain dicts. It writes them as text, which `parse` reads: easier to
extend than trees, where a new sort needs no expressions from `generate.omg`.
In three programs of ten the classes come from two files, one with the parents and one with
procs that make a class from a parent they get, imported in either order: whichever comes first
is compiled before anybody has read the other. Most of the others have interfaces, which stand in types
and behind `is`, also while fields are taken away.
`coroutines.omg` writes a sixth sort, as text too (`--coroutines 1`): procs that stand
still between the parts of a list, in an argument, in `finally`, in a method or in an
operator of a class, and somebody who goes from one to the other, ends some early and lets
go of others. The reference does this with coroutines of its own, so a mistake that machine
code makes there may be made twice. The other ways show it.
`imports.omg` writes a seventh sort (`--imports 4`): files that import each other from
branches, loops, procs, classes, `finally` and `defer`. Each says when it runs, and some fail
the first times.
`small.omg` writes an eighth sort, as text (`--small 1`): small procs that call each other
and are called from loops, whose code machine code puts where the call was
(`src/backends/small.omg`). They change what they were given and what is global, end in
several ways, and other values wait meanwhile.

Then:

- the text parses to the same tree again;
- `omg --check` has nothing to say about it;
- `omg --fmt` leaves it the same program, and formatting twice is the
  same as once;
- on the VM, as machine code, through C and as JavaScript it prints what
  `reference.omg` says it prints, with the same exit code and the same
  kind of error at the end;
- when it ends with an error, all of them name the same calls in the
  traceback, with the same lines and columns.

`tasks.omg` stands beside all this. All ways to run a program share `std/tasks`, so to compare them
says nothing about it, and what has to come out depends on who goes on first. Its programs look at
what is promised whatever the order is (`tasks_rules.txt`): no task outlives its group, no error is
lost, what was sent and not received is still in the channel, nobody waits for what is there, no
sleep is too short and no time limit is exceeded. They have a clock of their own, which goes on when
all sleep, so they do the same each time.

What the language is about to get is written only if you ask for it with
`--with`, so that programs for the present toolchain stay what they are:
`operators` (classes whose objects can be added, compared, indexed, shown, ADR 80), `generators`
(ADR 84), `keys` (`{[a]: 1}`), `names` (`f(1, width: 3)`, ADR 86) and `cases`
(`case < 0, in xs if ready`, ADR 87).
The reference knows them from the text of the decisions. Whoever finishes something
of the kind takes its name out of `gn_with` in `generate.omg`.

`reference.omg` is a small interpreter that walks the syntax tree. The
four back ends share one compiler, so comparing them with each other
cannot show a mistake in it: they would all be wrong together. The
reference uses the compiler's parser and nothing else of it. The
conformance corpus holds the reference to account (`fuzz corpus`).

**Damaged programs** (`fuzz syntax`). `damage.omg` takes some statements
of a real program and removes, repeats, swaps or replaces a few pieces.
The compiler has to answer with a proper error, or else with a program
that all back ends can turn into code and that the formatter keeps as it
is. A traceback, an internal error or 20 seconds of silence is a failure.
Nothing damaged is ever run: it might delete files.

### With a runtime that looks after its memory

What is used after it was freed often still gives the right answer. The runtime
in `tests/memory/checked.omg` ends the program there with "memory: ...". A copy
of the toolchain with it, for the fuzzer to use:

```sh
mkdir /tmp/checked
cp -r bin/omg bin/x64 bin/std /tmp/checked/
bash tests/memory/apply.sh /tmp/checked/x64
/tmp/fuzz programs --omg /tmp/checked/omg --seed $RANDOM$RANDOM --count 1000000 --seconds 600 --ways built
```

## When it finds something

It prints the seed and what differed, and leaves the program in `--dir`
(`/tmp/omg-fuzz` unless you say otherwise), one of several files in a
folder of its own as `p.omg` and the files it imports. Two fuzzers that run at
the same time each need a `--dir` of their own. Each program has a seed of its
own, so this is enough to see one again:

```sh
/tmp/fuzz programs --seed 1234 --count 1 --shrink
```

`--shrink` cuts the program down to a few lines that still go wrong the
same way. `/tmp/fuzz shrink FILE` does that for a file. The same seed
only gives the same program with the same version of `generate.omg` and
the same files in `known/`, so keep the program and not the seed.

Then find out who is right. It can be the reference:
[`docs/agents/language.md`](../../docs/agents/language.md) decides, and
where it says nothing, that is worth a sentence there. If it is a bug,
fix it with a case in `tests/conformance/`, which runs every way.

## Known differences

A bug that is not going to be fixed at once gets a file in `known/`: the
smallest program that shows it, with a comment that says what is wrong
and one of these lines:

- `# ways: vm js`: two ways of running it that do not agree;
- `# wanted: SyntaxError`: the kind of error the VM ought to end with,
  or `none`.

One that does not compile ends in `.txt` and not in `.omg`, because every
`.omg` file in the repository has to compile (the VS Code extension's
tests check that).

`reference.omg`, `generate.omg`, `print.omg` or `fuzz.omg` then has to
look for its name among the known ones and steer round it, so that it
does not hide everything else. When the bug is fixed `tests/fuzz.sh` fails and says so.
**Delete the file then**, and nothing else: that is what makes the fuzzer
test the area again.

## Files

| File | What it does |
| ---- | ------------ |
| `fuzz.omg` | the command line, the checks, and running a program every way |
| `generate.omg` | writes random programs. Expressions are built for a type, and now and then for a wrong one |
| `print.omg` | syntax tree to text |
| `reference.omg` | says what a program does |
| `shrink.omg` | makes a failing program smaller |
| `loops.omg` | writes procs that compute with lists in loops |
| `sure.omg` | writes programs in which the kinds of all values can be known |
| `fields.omg` | writes procs that take several fields of a dict in a row |
| `typed.omg` | writes classes whose fields have types, and what stores into them |
| `coroutines.omg` | writes procs that stand still and go on later, and who runs them |
| `imports.omg` | writes files that import each other from everywhere |
| `small.omg` | writes small procs that call each other, whose code machine code puts in place of the calls |
| `tasks.omg`, `tasks_rules.txt` | writes and runs programs of tasks, which look at themselves |
| `damage.omg` | breaks real programs |
| `mistakes.omg`, `mistakes.txt` | puts mistakes into the toolchain to see whether the fuzzer finds them |
| `prelude.omg` | a few procs at the top of every random program, which print values in a way that shows their types |
| `known/` | bugs that are known and not fixed |

## Does it find anything?

No failure in a thousand programs means little by itself: the programs may
never do what goes wrong. `mistakes.txt` has mistakes to put into the
toolchain, most of which it once had, and `mistakes.omg` puts them in one at
a time and has the fuzzer look for each:

```sh
bin/omg --build tests/fuzz/fuzz.omg /tmp/fuzz
bin/omg tests/fuzz/mistakes.omg bin/omg /tmp/fuzz /tmp/mistakes
```

Do that after a change to `generate.omg`, and add a mistake for each new
thing that it writes. On 2026-12-25 it reported 6 of the first 19 that were
tried; the mazes and the names that hide each other came from that. Now it
reports all 42 in the file, most of them within 75 seconds; the slowest
needed three minutes. (The file has more since. A mistake in a runtime counts
only since 2026-12-26: before, the copy in which it was put was not the one
that is used.) Some are chance (`aliases-leak-in`, `aliases-not-back`,
`check-either`, `kinds-row`, `kinds-word`): one that is missed deserves another
seed before it is called missed.

## What it does not cover

Files, sockets, windows, foreign functions and raw mode. The programs of
the corpus run the reference through a part of `std/`; random ones do not
use it.
Loops are counted and procs only call ones above them, so nothing here
tests a program that runs for long. The kinds of errors are compared and
their wording is not, as everywhere in `tests/`.

A change to the language usually needs a change in `reference.omg`, and
a new feature is only tested once `generate.omg` writes it.
