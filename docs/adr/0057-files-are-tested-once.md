# 57. The same files are tested once, by several machines

2026-12-29. Accepted.

## Context

About a dozen threads work on OMG, and a change goes in only when GitHub has tested it on
top of `main`. A run took 27 minutes. One Linux, one Windows and one macOS machine set that time,
because each did all suites. GitHub gives an account 20 machines at a time, 5 of them with
macOS.

After the merge the same happened again on `main`, with the same files: a branch that was
rebased gives `main` exactly what its own run has tested. All 25 runs on `main` between 26 and 29
December were of that kind. Nine of them failed, in checks that fail now and then (at least two had
found a real mistake that way), and each took the machines from the next pull request.

## Decision

**The suites are shared among machines.** `tests/run.sh --part 1/3` does what the first of three
machines gets. That is worked out from [`tests/seconds.txt`](../../tests/seconds.txt), which says how long
each suite takes: the longest first, each to whoever has the least to do. Each suite is in
exactly one part, whatever that file says, and `tests/scripts.sh` checks it.
`scripts/ci-systems.sh` says how many machines a system has.

**Files that were tested are known by the name that Git has for them.** When everything in the run of a
pull request has passed, its last job leaves an artifact named after the tree of the commit
that it tested. The run on `main` looks for the tree of its own commit
(`scripts/ci-tested.sh`). If it is there, nothing is tested again, and the run is green. If the
pull request did without macOS and ARM, those are tested now. If there is no such mark, or GitHub
does not answer, everything is tested.

A pull request looks for that mark as well. Large changes stand on top of each other, and each is
tested together with all below it while the first one still waits to be merged. When it is its turn,
it is rebased on `main`. That gives its commits new names and leaves every file as it was, so the run
of the rebased version finds the mark and is green at once. One byte that is different, and
everything is tested again. The dry run of a release, which needs a Mac too, does the same with a
mark of its own. What is published is always built and tried.

**What had no machine is started again.** GitHub cancels a job that got no machine for a quarter of an
hour. That happened to 30 of the last 188 jobs for macOS, and each time the pull request stood
still until somebody had seen it. When everything else in the run has passed, `scripts/ci-again.sh`
starts such jobs again, three times at most. For the same reason macOS gets no more machines than it
needs: with three, two runs in five would miss one.

The rule for merging stays: read by somebody, on top of `main`, and green on that version.

## Why not something else

- **Leave out suites that a change cannot reach.** Somebody has to keep the list of what reaches
  what, and nearly everything uses `std/`, `tools/ui` and `bin/`. Joined pull requests change
  something everywhere anyway.
- **Try a failed check again by itself.** About half of the checks that failed "by chance" had
  found a real mistake, such as a kernel that stopped when its terminals were full. Nobody
  would look at them any more.
- **No runs on `main` at all.** Nobody would see that a change was merged without being on top of
  `main`, and a release asks for a green run there.
- **Trust the number of the pull request, or its last commit.** GitHub tests the pull request
  merged into `main` as that was then. Only the tree says what it was.

## Consequences

- A pull request that was not on top of `main` leaves a mark that fits nothing, and `main` is tested as
  before.
- A mark from a fork does not count: anybody could make one there. Whoever may push to this repository
  could make one too, but could as well change the workflow.
- What fails once in a hundred runs is seen less often, since there are fewer runs. So look at such
  a failure when it comes, and do not only start it again.
- The kept executables for macOS ([`scripts/cc-cache`](../../scripts/cc-cache/cc)) come from runs on
  `main`. When nothing is compiled there, a new pull request compiles more in its first run. All of it is
  about three minutes for one machine.
- When a suite gets much longer, change its line in `tests/seconds.txt`. A wrong number makes one
  machine finish later than the others, and nothing else.
- `.github/workflows/again.yml` runs what is on `main`, with the right to start jobs again. It never
  runs anything from a pull request.
