# When OMG is ready for real work

"Production grade" can mean anything. This page says what it means here: for each part of the language and its
tools, what has to be true, and how anybody can see that it is. Without a way to see it, a line does not belong here.

- **1.0** in front of a line: it is needed for version 1.0 ([ADR 83](adr/0083-what-stays.md#10)). The others make
  OMG better, and it can go without them for a while.
- *Today* is **yes** when the proof is there and passes for every change, **partly** when some of it is, and **no**
  otherwise. Whoever changes that changes the line, with the pull request that brings the proof.
- [STATUS.md](../STATUS.md) rates the parts from 0 to 5. A part gets a 5 when all of its lines are *yes*.

OMG OS, the browser and the other programs in `tools/` are not on this page. They are tests of the language: the
largest programs there are in it.

## The gaps, in order

What stands between today and 1.0, the most important first. The number is the item in [the backlog](../BACKLOG.md).

1. **Nobody outside has built something with it.** Everything below can be yes and OMG still be wrong for the
   work people have. Nothing replaces ten programs by other people.
2. **What cannot be repaired later without breaking programs** has to be repaired now:
   [the list](#what-should-change-before-10).
3. **Nobody knows how a program behaves after a week**, or when memory, the disk, or the network gives out (L68).
4. **A server has to do many things at once** without being written as one large loop (L62), and speak HTTP and TLS from
   `std/` (L64).
5. **A large program whose values hold each other stands still for up to a second** (L52): 300,000 sessions that
   know their users, and users that know their sessions.
6. **Types stop at the fields of a class** and at what is in a list (L61). Large programs need them there.
7. **Packages have no public place** (L66).
8. **Nobody outside has reviewed the cryptography** (K29), and there is no address for reports of security faults.
9. **The debugger and the editors work best on Linux** (L70, L57).

## The language

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | Every rule is written down once, and has a name | [`docs/spec/`](spec/README.md); the suite `spec` runs the examples of each rule in all four ways, and fails for a rule that has neither a test nor a reason | yes: 13 chapters and a grammar |
| **1.0** | A program does the same on the interpreter, in machine code, through C and in JavaScript. What differs is in a list, and is allowed or a mistake | `conformance`, `parity`; random programs in `fuzz`; [the list](spec/13-differences.md) | yes: no mistake on the list is known that was not repaired |
| **1.0** | A program of an older version runs, or the changelog says why not and what to write | `kept`: the programs of each released version, as they were | yes, since 0.2.0 |
| **1.0** | Nothing is left that is known to be wrong and can only be repaired by breaking programs | [The list below](#what-should-change-before-10) is empty | no |
| **1.0** | An error can be told from another by its kind, on every system | `system_errors` and `error_kinds` in `conformance`; [ADR 93](adr/0093-kinds-of-errors-have-parts.md) | yes |
| | Types can say what a program holds: fields, items of lists, procs, types with parameters | `types`; the modules of `std/` and the compiler carry them and `--check` finds nothing | partly |
| | People outside the project have written programs that others use | A list of them | no |

## The compiler

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | Whatever text it gets, it ends soon with a program or with an error that has a place. It never crashes | `syntax`, damaged programs in `fuzz` | yes |
| **1.0** | What it makes is right | Random programs give the same as an interpreter that shares no code with it. Before a release, 100,000 of them since the last change of `src/`, on each way | partly: some hundred in every run, thousands by hand, nobody counts them for a release |
| **1.0** | A mistake that can be known before the program runs is told before it runs, with line, column, and what was probably meant | `syntax`, `places`; [ADR 95](adr/0095-a-name-that-nothing-declares.md) | partly: names, but not yet the number of arguments of builtins and of procs of other files |
| **1.0** | A mistake that shows while it runs names the file, line and column of every call on the way | `places` on all four ways; [ADR 90](adr/0090-a-place-is-a-line-and-a-column.md) | yes |
| **1.0** | A large program compiles, or is told which limit it has reached | `spec`: 20,000 variables in one proc, 5,000 blocks in each other; the browser | partly: macOS interprets programs of more than about 4 MB without a word (L56) |
| | The same source gives the same bytes on every computer, and the compiler can be built from its source without trusting its authors | `rebuild`, `scripts/check-bin.sh` in CI; [ADR 39](adr/0039-binaries-anybody-can-check.md) | yes |
| | It gets no slower without anybody noticing | `speed.yml` compares each change with main | yes |
| | There is one front end | The language server is made of the compiler; ADR 91 | partly: being joined, the extension for VS Code had its own |

## Programs while they run

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | No program without `ffi_` and raw mode reads or writes memory that is not its own | `memory`; `sanitize` for C; random programs | yes for everything that was tried |
| **1.0** | A server that has run for a week takes as much memory as after an hour, as many files, and answers as fast | `long`: a day before each release on each system, 20 seconds in every run | partly: an hour with 12 million calls on Linux, machine code and C |
| **1.0** | When memory, the disk, files, processes or connections run out, the program gets an error that it can catch, and works again when there is some | `long`; a limit on each of them | partly: files, disks, connections, programs, and lists that are asked for at once with a length. A program that takes the last memory bit by bit ends |
| **1.0** | It uses all processors, and waits for many things at once, without a loop written by hand | [ADR 76](adr/README.md); a server with 10,000 connections | no: copies of the program (`std/workers`) and one loop over `tcp_poll` |
| **1.0** | It stands still for no more than 5 ms to look for values that hold each other | `bench` with 1,000,000 values, and a service whose sessions and users come, go and know each other | no: 5 ms in machine code when the values stay, but up to 830 ms when 300,000 of them come and go; longer through C |
| | It is about as fast as programs in languages of its kind | [Measurements](../benchmarks/) beside Python, Node, Lua and Go, with what loses | partly |

## The library, `std/`

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | One style: names, order of parameters, options, errors | [ADR 77](adr/README.md); a suite that reads the modules | partly |
| **1.0** | Every proc says what it takes and gives, with types, words and an example that is run | `manual` runs the examples of `docs/std` | partly |
| **1.0** | What reads data from strangers takes no more time and memory than the size of the data allows, and raises for the rest | Damaged and made-up data for each such module | partly: JSON, TOML, CSV, expressions, archives |
| **1.0** | Everything that has a reference is compared with it | Vectors of the standards, and other programs for the same thing | partly |
| | What most programs for work need is there: HTTP both ways, TLS, archives, databases, logs, settings, dates | A service, a tool for the command line and a job that runs at night, each written with nothing but `std/`: the suite `work` | partly: written, being joined; HTTP and TLS are missing, logs and settings too |

## The tools

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | What `omg --check` calls wrong is wrong | `types`: 15,040 lines of random programs that it called wrong did fail | yes |
| **1.0** | The formatter changes no program and does nothing the second time. There is one for the command, the editors and `tools/dev` | `fuzz` formats what it makes; `fmt` gives programs other spaces, and they have to come out the same; all files of this repository | yes |
| | The debugger works on every system, for every program | `debug` on Linux, Windows, macOS, x86-64 and ARM | partly: at full speed on Linux with x86-64, through the interpreter elsewhere; not yet seen on a real Mac |
| | An editor shows mistakes, names and help in less than 50 ms after a key, for a file of 10,000 lines | `lsp` | yes on Linux |
| | `--profile` names the procs and lines that take the time, and `--test` runs tests beside each other | `driver` | partly |

## The systems

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | Every change to the language passes its suites on Linux and Windows on x86-64, Linux on ARM and macOS on ARM, on real machines, before it goes in | CI | yes |
| **1.0** | What does not work on one of them raises `Unsupported` and is in [known issues](agents/known-issues.md) | `system_errors`; the page | partly |
| **1.0** | It is installed with one line, and taken away with another | The release run does it on each system; [ADR 82](adr/README.md) | partly |
| | macOS on Intel's processors and Windows on ARM get machine code | CI | partly: written for Intel Macs, being tried on them; Windows on ARM runs the programs for x86-64 |

## Packages

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | A package that was fetched is the one that its author signed, today and in a year | `pkg`: servers that lie, changed files, old lock files | yes in the tests |
| **1.0** | The same `omg.lock` gives the same files on each system | `pkg` | yes |
| | There is a public place for packages, and rules for names, for taking one back, and for whoever disappears | L66 | no |
| | A package can say which versions of OMG it works with | `omg` in `omg.toml` | yes, the oldest |

## The documents

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | Somebody who can program writes a useful tool on the first day, with nothing but the pages | Five people who do it, and where they got stuck | no |
| **1.0** | Every example runs | `docs`, `manual`, `spec` | partly |
| **1.0** | What is known to be wrong is written down where users look | [Known issues](agents/known-issues.md); a line there has a test that shows it | partly |
| | Every builtin, option and module is explained, with its errors | The suites compare the pages with the compiler | yes for builtins and options |

## Security

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | Somebody who finds a fault knows whom to tell without telling everybody, and gets an answer in days | `SECURITY.md`, and faults that were handled that way | no |
| **1.0** | Cryptography and TLS were reviewed by somebody who does that for a living | The report, and what was changed | no: only by agents of this project, and vectors such as those of Project Wycheproof |
| **1.0** | A program that reads what strangers send can lose memory, time or its own data, but never control | `memory`, `sanitize`; addresses by chance and no memory that is both written and run ([ADR 40](adr/0040-programs-anywhere-in-memory.md)) | yes for everything that was tried |
| | A program can give up its rights | `process_confine` ([ADR 45](adr/0045-a-program-gives-up-its-rights.md)) | on Linux, OMG OS and macOS |

## Releases

| | What has to be true | How it is seen | Today |
| - | ------------------- | -------------- | ----- |
| **1.0** | A release is made by a machine from a tag, tried on each system before anybody can fetch it, and says what can break a program | `release.yml`; the changelog's *Can break a program* | yes |
| **1.0** | Whoever fetches it can see that it is ours | Checksums, and a signature or an attestation of the machine that built it | partly: checksums |
| **1.0** | It is known how long a version gets repairs, and they come | [ADR 83](adr/0083-what-stays.md#repairs-for-older-versions); a repair made for an older version | partly: decided for the time before 1.0 |
| | More than one person can make a release | It was done | no |

## What should change before 1.0

After 1.0 these would break a promise. Each is decided when it is built, with what the programs of this repository
and of `tests/kept` do.

| Today | Better | Where it stands |
| ----- | ------ | --------------- |
| `"5" * 3` is 15 but `"5" + 2` is `"52"`, `"2" ** 3` is 8.0, `"3" & 1` is 1, `-"5"` is -5, and `sqrt("4")` is 2.0 where `floor("4")` is a TypeError: texts are numbers in some places | A TypeError. `int()` says what is meant | open; first count who uses it |
| `int(none)` is 0, `+none` is `none`, `+[]` is `[]`, `+true` is `true` where `-true` is -1 and `true + 1` is 2 | A TypeError | open |
| `["1", none]` is shown as `[1, ]`, so nobody sees what is a text and what is nothing | As it is written in a program: `["1", none]` | decided ([ADR 103](adr/0103-texts-in-lists-are-in-quotes.md)), not built |
| `"total: " + none` is `"total: "`, and `emit none` prints an empty line | `none` as a word, or a TypeError for `+` | open |
| A file that is no UTF-8, one saved as Latin-1, compiles, and its texts have broken letters | A SyntaxError with the line | being built |
| Every key is a text: `d[none]` and `d[""]` are the same entry, and so are `d[1]` and `d["1"]`, `d[[1]]` and `d["[1]"]` | A key that is no text and no whole number is a TypeError, until there are maps with any key (ADR 89) | open |
| `stdin_readline()`, `pty_read()` and `executable_path()` give `false` when there is nothing, `env_get()` and `udp_recv()` give `none` | `none` everywhere | open |
| `type_of()` gives numbers | Names, as in types: `"Int"` | open |
| `file_mtime`, `time_ms` count in ms, `file_info` has more; two ways to ask the same | One | open |
| `0 ** -1` is `inf` and `(-8) ** 0.5` is `nan`, but `1 / 0` and `sqrt(-8)` are errors | A ZeroDivisionError and a ValueError | open |
| A file whose first import was passed over (`if`, `try`) does not run at the next one, whose names are then not there | It runs where an import of it is first reached | open |
| `return`, `break` and `continue` in `finally` make an error disappear | A SyntaxError, as they are in `defer` already | open |
| A call of a built-in function with a wrong number of values fails when the line is reached, one of the file's own procs before the program runs | Before it runs, both | open |
| `ascii("ab")` and `bytes_to_string([300])` are a TypeError, `to_bytes([300])` a ValueError | A ValueError: the kind is right | open |
| `if false { import "nothing" }` runs, while a name that nothing declares is an error there | An error | open |

