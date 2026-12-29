# 81. Packages for everybody: Git repositories, and a list that needs no server

2026-12-29. Accepted; built, tested. The public list itself is not set up yet.

## Context

[ADR 11](0011-packages.md) gave OMG packages and signed sources, which anybody can run for their own
people. Nobody could find or get a package of somebody they do not know. Other languages have a central place for that,
and most of what went wrong there went wrong in a few ways:

| What happened | Where | What follows here |
| ------------- | ----- | ----------------- |
| code ran while a package was being installed | npm, PyPI, build scripts of Cargo | nothing of a package runs (ADR 11) |
| accounts of authors were taken over, and bad versions were with everybody within hours | npm, PyPI | authors sign with a key of their own; new versions wait three days; the lowest version that will do is taken (ADR 11) |
| names almost like known ones | all | refused in a list, and "did you mean" |
| a public package with the name of a private one | npm, PyPI | a need is met by the source that it came from (ADR 11) |
| a small library that suddenly used the network | npm | `omg-pkg` says what the code can reach, and when that grows |
| versions were deleted or replaced | npm | archives are kept for good, with their hashes; a version can only be withdrawn |
| a package held something else than its repository | npm, PyPI | what is packed is a commit, which everybody can look at |

We also have no money for a server, and nobody to watch one at night.

## Decision

**A Git repository is a package** as soon as it has an `omg.toml` and a tag like `v1.2.0`. `omg-pkg` speaks Git's protocol over `https`
itself. `omg.lock` keeps the commit and the SHA-256 of the files, since a tag can be moved and SHA-1 is weak. Nobody
has to be asked, and nothing has to be set up. This is what most people need first.

**A public list is an ordinary signed source** (ADR 11), made of files that any web host shows. To begin with that is a
repository on GitHub with GitHub Pages. An author sends one small signed file by a pull request, a machine checks it, a
person looks at new names. There are no accounts of ours, no uploads and no database.

**Authors sign, and the list signs.** An author's file says name, version, repository, commit and SHA-256, and has the signature of a key that
never leaves the author's computer. `omg.toml` in the repository names that key, so whoever signs is somebody who can write there.
The list has the signature, everybody who gets the package checks it again, and a package with another author
than before is refused until somebody says yes. So whoever takes over the list, or an account on GitHub, cannot give people a new
version of what they have.

**The key that people trust is not the one that signs every day.** It lies in a drawer and vouches for the other one for 400 days.
The one in the machine can be replaced without anybody noticing.

**What compiles strangers' code has no secret, and what has a secret compiles nothing.** They are two workflows.

**What code can reach is read from its source.** Only builtins get out of a program in OMG, and whoever uses one has to write
its name. So the compiler's tokenizer is enough to name everything that a package cannot do. Every place where such a name
stands counts, and every file that is imported, whatever it is called. It is told to people and written into `omg.lock`; it is
not enforced when the program runs.

**A new version is higher than those before it.** The oldest version that will do is taken, so a lower number that comes out
later would get to people at once. A list refuses it, and a version of the last three days is passed over while there is another.

**The list is only what was accepted.** The machine that signs it compares it with the signed files in the repository each time,
and with a new key looks into every archive again. So whoever had its key loses with the key everything that was done with it.

## Why not something else

- *A registry with accounts*, as others have. It has to be programmed, paid, watched and defended, and it is worth attacking.
- *Only Git repositories*, as Go began. Then nobody finds anything, names are long, and what an author deletes is gone.
- *Signing through an identity service* (Sigstore). There would be no key to lose. But one has to believe a service, its
  certificates and its log, and to be online. A key in a file is what `signify` does, and 200 lines.
- *A chain of keys for each author*, so that an old one can name the next. Rare, and hard to explain. The keepers write a
  new key down instead, and everybody who has the package is asked.
- *A date until which the list is good*, so that nobody can hold back a newer one for long. The machine would have to sign every day although
  nothing has changed, and when it stops, nobody can install anything. `omg-pkg source list` shows how old a list is.
- *Limits at run time* on what a package may do. All packages of a program share its memory and its builtins, so that
  would need another kind of module in the language.

## Consequences

- Whoever adds a repository by its address believes whoever can write there, for the versions to come. Only the list has authors' keys and the wait.
- A repository on GitHub has to be there for every new version, and an author needs an account at GitHub to send one in. Whoever does not
  want that can mail the file to a keeper.
- An author who loses the key needs a keeper. A keeper who loses the key of the list needs a new list.
- The whole list is fetched each time. That is good for some thousand versions ([figures](../14-keeping-a-list.md#how-large-it-can-get)).
- A person has to look at every new name. If that gets too much, more keepers are needed, not less looking.
- `omg-pkg` is in every release from now on, and knows the public list from the file `packages.toml` beside it, once there is one.
