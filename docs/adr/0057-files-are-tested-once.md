# 54. The same files are tested once, by several machines

2026-12-29. Accepted.

## Context

About a dozen threads work on OMG, and a change goes in only when GitHub has tested it on
top of `main`. A run had 13 jobs and took 27 minutes. Three of them set that time: all suites on one Linux, one
Windows and one macOS machine. GitHub gives an account 20 machines at a time, 5 of them
with macOS.

After a merge the same happened again on `main`, with the same files: a branch that was
rebased and is merged with "Rebase and merge" gives `main` exactly what its own run has tested. Of
twelve such runs since 2026-12-27 four failed, all by chance, and each run took 13 machines from the
next pull request.

## Decision

**The suites are shared among machines.** `tests/run.sh --part 1/2` does the half of the
suites that the first of two machines gets. Who gets what is worked out from
[`tests/seconds.txt`](../../tests/seconds.txt), how long each suite took: the longest first, each to
whoever has the least to do. Each suite is in exactly one part, whatever the file says, and
`tests/scripts.sh` checks that. `scripts/ci-systems.sh` says how many parts a system has.

**The files that were tested are known by their name in Git.** When everything in the run of a
pull request has passed, its last job leaves an artifact named after the tree of the commit it
tested. The run on `main` looks for the tree of its own commit (`scripts/ci-tested.sh`). If it is
there, nothing is tested again, and the run is green. If the pull request did
without macOS and ARM, those two are done now. If there is no such mark, or GitHub does not
answer, everything is tested.

## Why not something else

- **Leave out suites that a change cannot reach.** Somebody has to keep the list of what
  reaches what, and nearly all programs use `std/`, `tools/ui` and `bin/`. The rule for macOS stays as
  it is; a finer one can come when joined pull requests are not the usual way any more.
- **Try a failed check again by itself.** About half of the checks that failed "by chance" had found a real mistake. They would not be
  looked at any more.
- **No runs on `main` at all.** A change that was merged without being on top of `main` would not be seen, and a
  release asks for a green run there.
- **Trust the number of the pull request, or its last commit.** GitHub tests the pull request merged into `main` as it was then. Only the tree says what that was.

## Consequences

- A mark from a fork does not count: whoever can change the workflow there can make one.
- A pull request that was not on top of `main` leaves a mark that fits nothing, and is tested again. So the rule "rebase
  first" also saves the machines.
- On `main` nothing is compiled anew on macOS any more unless something is tested there, so the kept
  executables there ([`scripts/cc-cache`](../../scripts/cc-cache/cc)) get older. The first run of a pull request compiles what has
  changed since, which is at most 3 minutes.
- What fails only once in a hundred runs is seen less often, since there are fewer runs. The `Seconds each suite took` at the end
  of a log and the logs of the machines say more about each.
- When a suite gets much longer, change its line in `tests/seconds.txt`. A wrong number makes one machine wait for the
  other, and nothing else.
