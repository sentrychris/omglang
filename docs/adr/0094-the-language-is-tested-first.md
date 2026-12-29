# 94. A change to the language is tested first with what it can break

2026-12-29. Accepted. Chris allowed it on that day, because it lets a change into `main` after fewer
tests than before.

## Context

A dozen threads now change the language, its library and its toolchain at the same time. GitHub gives us
twenty machines at a time, and one run took all of them: 112 suites on four systems, and OMG OS in QEMU. So
changes waited for each other. 82 of those suites test programs written in OMG, such as the desktop, the
browser and the kernel, and take three fifths of the time.

## Decision

**The suites are in two groups.** `tests/run.sh language` tests the language, `std/` and the toolchain;
`tests/run.sh programs` the programs. The list in `tests/run.sh` names the programs. A suite that nobody
has put there belongs to the language, so a new one is run more often than it has to be, not less.

**A pull request that touches only the language runs a smaller set.** Those are `src/`, `bin/`, `std/`, `docs/`,
`examples/`, the scripts that build `bin/`, the language server, `omg-pkg`, and the tests of all these.
`scripts/ci-systems.sh` has the list and tells it from the names of the files.

| | Before the merge | On `main`, right after it |
| --- | --- | --- |
| suites for the language | Linux, Windows, ARM and a Mac | |
| suites for programs | Linux | Windows, ARM and a Mac |
| OMG OS in QEMU | yes | |
| `bin/` against its source, sanitizers, the toolchain alone, VS Code | yes | |

Chris allowed leaving OMG OS out when the change does not alter it. We tried that, building the whole system with the omg from
before the change and with the new one, and comparing the bytes. But omg and `std/` are on its disk, so every
change to them alters it. It would have saved something only for a change to tests or examples, and is not in here.

**Everything else is tested with everything**, as before. A change that touches the language and one file of a program is
such a change, and so is one to the workflows, to `tests/run.sh`, `tests/lib.sh` or `tests/seconds.txt`, or to this rule. Only OMG OS alone, or
pages alone, still do without ARM and macOS.

**A release needs all of it.** The mark of [ADR 57](0057-files-are-tested-once.md) says with what the files were tested, and
the run on `main` does the rest. `release.yml` only takes a commit whose run on `main` is green.

**When `main` is red after such a merge, its repair is the next thing to merge**, before anything else.

## Why not something else

- **Find out for each suite what it reads.** The compiler reaches every program, and somebody would have to
  keep a list of what else reaches what. Two groups need none that can be wrong in the dangerous direction.
- **Leave the programs out before the merge.** They are the largest programs there are in OMG, and find mistakes
  of the compiler that the small tests do not. On Linux there are enough machines for them.
- **No Mac before the merge.** Then `main` would be red now and then, and a dozen threads build on it.
- **Test only at night.** Nobody would know which of ten changes it was.

## Consequences

- A mistake that shows only in a program on Windows, ARM or macOS is found on `main`, about a quarter of an
  hour after the merge. Among 24 failed runs of the branch where the language was changed, 25 to 29 December, two had one,
  and both had failed in suites for the language too. Those changes were mixed with others, so this
  says little about what is to come. If `main` turns red this way often, this decision is wrong.
- Whoever changes the machine code for one system should try the programs there first:
  `scripts/try.sh --on arm programs`.
- Keep a change to the language and one to a program apart.
- A new suite needs a line in `tests/run.sh`, and so a full run. A test that fits into a suite that is there does not. A
  suite for a new program also goes into the list of programs there.
- To leave out more, or to call more files a part of the language, needs a person's yes again.
