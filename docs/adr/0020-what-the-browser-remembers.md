# 20. What the browser remembers stands in files that running browsers share

2026-12-25. Accepted; built.

## Context

The browser forgot everything when it was closed. Nobody stayed logged in,
which made it a program for looking at pages. What it has to keep are
cookies, which servers are only asked over HTTPS, what sites have in
`localStorage`, and the history: some thousand small things, of which a
few change with each page.

Three things make that harder than writing a file. Several browsers run at
the same time, and a login in one should be one in the others. The program
or the machine can stop in the middle of a line. And a cookie is as good as
a password, so nobody else may read it, not even for the moment between
making a file and changing its mode.

## Decision

`tools/lib/keep.omg` is a small store of names and values for this, and
knows nothing about browsers.

- Every running program appends to a file of its own, and reads those of
  the others. A line has a checksum, the time, the name and the value. The
  latest time counts, wherever it stands.
- There is no lock and no program in the middle. A line that is not whole
  does not count, and does not harm the ones before it.
- From time to time one of them writes all that still counts to a new file,
  whose last line says how much of which other files it covers. Those are
  removed five minutes later. When the new file did not reach the disk as a
  whole its last line is missing, and the old ones still count.
- Files are made under a umask that leaves the owner alone with them. A
  folder that is a link or belongs to somebody else is not used, and the
  browser says so and goes on without.
- What was dropped is mentioned for ten minutes more, so that a program
  that has not heard of it does not bring it back. Long names are mentioned
  by a sum. The history is kept by sums of the addresses altogether, so that
  "this one was dropped" does not say which.
- Forgetting everything writes the store anew at once and removes the old
  files.

`tools/browser/profile.omg` says what is kept and for how long. A private
window is a browser to which nobody has given a folder: everything works
the same way, in memory.

## Why not something else

- **A database, such as `tools/sql`.** What large browsers do, with SQLite.
  Ours has one program at a time in mind, and the language has no call to
  lock a file.
- **One file, written anew each time and renamed.** Simple, and right for
  settings. With two browsers the last one wins, and logins of the other
  are lost.
- **One file to which all append.** Tried first. When one program replaces
  it while another has it open, lines go to a file that is no longer there.
  The test with four programs that are stopped at random lost some.
- **A process that owns the data, asked by the others.** It would have to be
  started, found, and survive, on four systems. When windows, sound and
  network move to processes of their own, this can be looked at again.
- **Encrypting the files.** The key would have to lie beside them until the
  system has a place for keys that opens when one logs in. An encrypted disk
  (I6) covers a stolen computer. A program of the same user is not covered
  by either.

## Consequences

- There is no `fsync` in the language yet, so a power cut can take what the
  system had not written, on Linux up to half a minute. It cannot damage what was
  there before.
- For the same reason old files are removed late, but when everything is to
  be forgotten: then at once.
- Times decide who wins. A clock that is set back does not make old lines
  win: a change to a name always has a later time than what it changes. Nor
  can somebody get ahead of the clock by changing something all the time,
  since nobody could forget that then.
- Each running browser looks into the folder once a second.
- What a page can cause is bounded: 5 MiB for each origin and 50 MiB for
  each owner of a name, 100 KB written a second, two addresses in the
  history for each thing that the user does. What goes over a limit pushes out
  other things of the same owner first.
- A program that only notes something about an entry, or finds it out of
  date, says so with the time of what it has seen (`amend`, `retire`). So
  it cannot undo what another program has just written.
- Whoever adds something to be remembered gives it a store in
  `profile.omg`, and thinks of `forget_all()`.
- Logins that end with the browser came into the files with record
  [23](0023-a-window-is-a-program.md), for as long as a window is open.
