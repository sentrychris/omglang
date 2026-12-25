# 3. One thread at a time changes `src/` and `bin/`

2026-12-24. Accepted.

## Context

`bin/omg` and `bin/omg.exe` are committed, so that a clone works with
nothing installed, and CI fails when they were not built from the `src/`
beside them. They are binary files of 5.8 MB. Two branches that both
rebuilt them conflict every time, and the conflict cannot be merged: the
second branch has to rebase, rebuild and run its tests again.

## Decision

Work that changes `src/` runs in one thread at a time: the language lane
of the backlog. Other threads that need something from the compiler or a
runtime ask for it, or wait for their turn. `bin/` keeps its own commit,
as before.

## Why not something else

- **Stop committing `bin/`.** The promise that a clone is enough would
  go, and with it the bootstrap that needs no other compiler.
- **Let CI rebuild and commit it.** Then what is on main was built by a
  machine that nobody watched, and pull requests could not be tested
  with the binary they produce.

## Consequences

The language lane is the narrowest part of the project, so its items are
kept small and ordered with care. Each rebuild adds about 3.5 MB to the
history; if that becomes a burden, moving the binaries to release files
is the next thing to consider (T6).
