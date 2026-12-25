# 11. Packages: source from places that anyone can run, signed

2026-12-25. Accepted.

## Context

A program in OMG is one file and what it imports, by path. To use
somebody else's module you copy it, and nothing knows where the copy came
from or when it is old. OMG OS has the same gap from the other side:
every program is on the disk image, and a person who wants another one
has no way to get it (I4). Both need the same things: a name and a
version, a place to fetch from, and a reason to believe what arrives.

## Decision

**One kind of package serves both.** It is a directory with an
`omg.toml`: name, version, what it needs, and which of its files are
programs. A project uses the modules of its packages; a person installs
the programs. The tool for both is `omg-pkg`, an ordinary OMG program in
`tools/pkg/`.

**Packages are source.** They are built where they are installed, which
takes a second or two and works on every system `omg` builds for.
Nothing in a package runs while it is installed: there are no scripts,
and the manifest says all that happens.

**A project keeps its packages in its own directory `packages/`**, and
`import "packages/shapes" as shapes` finds them there from any file of
the project, also from inside other packages. Only one version of each is
there. The directory is not committed; `omg-pkg fetch` fills it again.

**Versions are three numbers.** `shapes = "1.2"` means 1.2.0 or a later
one with the same first number (below 1.0: the same first two). Of the
versions that everybody in the project can use, the *lowest* is taken,
as Go does it. So the same manifests give the same result on every day,
a new release changes nothing until somebody asks for it with
`omg-pkg update`, and finding the answer needs no search. When two
packages need versions that do not go together, that is an error which
names both.

**`omg.lock` is committed.** It says for every package the version, the
source and the SHA-256 of its archive. With a lock that fits the
manifest nothing is chosen anew, and an archive with other bytes is
refused, whoever signed it.

**A source is a directory of ordinary files**, on a disk or behind any
web server: archives (`.tar.gz`) and one signed list of them. There is
no server program and no central registry. A project names its sources in
its manifest, a person theirs in their settings. Every need of a package
must be met by the source that it came from, and a name that two sources
fill differently is an error until the project says which one it means.
So nobody can slip in a package by using a name that is taken elsewhere.

**The list is signed with Ed25519, in the files of OpenBSD's `signify`.**
The key is pinned when a source is added; over plain `http` it has to be
given by hand. The list holds the hash of every archive, so one check
covers all. It has a number that only rises, and a list with a lower one
than was seen before is refused. Its date is shown.

**Archives are not trusted either.** Only plain files with names that
stay inside are unpacked, within limits of size; links, devices, names
that differ only in case, and `..` are refused.

**Installed programs belong to the person**, in `~/.local`, where the
desktop looks already; `--prefix /opt` is for everybody. What was put
where is written down with the hash of every file. Files are prepared
aside and moved into place, so an upgrade that is cut off is completed
by the next command. Files that something else put there are never
replaced, and changed ones are not deleted.

## Why not something else

- **Built programs in the packages.** Faster to install, but one file for
  each system, and nobody could check that it was made from the source
  beside it.
- **The newest versions that fit**, as npm and Cargo do. Then a release
  by anybody changes what a fresh project gets, and the choice is a
  puzzle that can take long and has several answers.
- **A central registry.** It needs a server, accounts and people who
  answer for it. Sources like these can become one later: it would be a
  large source.
- **A signature by each author** instead of the source's owner. Then
  everybody has to find out whose key belongs to which package. Authors
  who want that run a source of their own.
- **git repositories as packages**, as Go has them. The computer would
  need git, and OMG OS has none.

## Consequences

- Whoever holds a source's key decides what its packages contain. The
  signature says who published, not that the program is harmless: an
  installed program can do what the person can.
- Somebody who controls the connection cannot change packages, but can
  hold back a newer list. Its date is all that shows it.
- Old versions have to stay in a source. One that is bad is marked as
  withdrawn and is not chosen any more.
- The secret key of a source is in a file without a password. Whoever
  wants one keeps it in `signify`, which can sign the list too.
- Installing for everybody on OMG OS needs root, and will go through the
  service of [ADR 10](0010-users-and-logging-in.md).
