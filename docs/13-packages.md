# Packages

A package is a directory with an `omg.toml`. It can hold modules for
other programs to import, programs for people to install, or both.
`omg-pkg` ([`tools/pkg/`](../tools/pkg/)) fetches packages into a project,
keeps to the versions that were chosen, installs programs, and runs the
places where packages come from. It is an ordinary OMG program:

```sh
omg --build tools/pkg/pkg.omg omg-pkg      # then put it into PATH
omg-pkg --help
```

There is no public collection of packages. You use the sources that you
or people you know run; [running one](#running-a-source) takes a
directory. Why it is made like this is in
[decision record 11](adr/0011-packages.md).

## Using a package

```sh
omg-pkg source add home https://example.org/omg      # once
omg-pkg new hello --program
cd hello
omg-pkg add shapes
```

`add` writes the package into `omg.toml`, chooses the versions of it and
of everything that it needs, puts them into `packages/`, and writes
`omg.lock`. From then on every file of the project can import it:

<!-- omg: part -->
```omg
;;;omg
import "packages/shapes" as shapes          # packages/shapes/shapes.omg
import "packages/shapes/round" as round     # packages/shapes/round.omg

emit shapes.circle()
```

`omg main.omg` and `omg --build main.omg main` need no more than that.
`omg.toml` and `omg.lock` belong in the repository. `packages/` does not
(it brings a `.gitignore` that says so): whoever clones the project runs
`omg-pkg fetch`, and gets the same bytes. If you want the packages in the
repository, delete that `.gitignore`.

| Command | What it does |
| ------- | ------------ |
| `add NAME` | takes the newest version; `add NAME@1.2` asks for 1.2 or later |
| `add --path ../shapes` | uses a package that is a directory of this computer, by a link, so your changes to it count at once (on Windows without the right to make links it is a copy, made anew by `fetch`) |
| `remove NAME` | and what only that one needed |
| `fetch` | makes `packages/` what `omg.lock` says. With `--locked` it is an error when that does not fit `omg.toml`, which is what you want in tests; with `--offline` only what was fetched before is used |
| `update` | raises the versions in `omg.toml` to the newest that need no changes in your program, and names newer ones that may |
| `list` | what is used, and who needs it |
| `check` | compares every file in `packages/` with the archive, and looks whether everything that is imported is also in `[needs]` |

Do not work inside `packages/`. If you did, `omg-pkg` notices and leaves
the directory alone rather than lose what you wrote.

## Which version you get

Versions have three numbers. A package raises the first one when programs
that use it have to be changed; below 1.0 the second one does that job.

`shapes = "1.2"` in `[needs]` means: 1.2.0, or a later one that needs no
changes, so not 2.0. When several packages need `shapes`, the highest of
these numbers counts, and the oldest version that satisfies it is taken.
So a release by somebody else changes nothing in your project until you
run `omg-pkg update` or `omg-pkg add`. When one needs 1.x and another
2.x, `omg-pkg` says who they are, and you have to decide.

To get a repaired version of something that you use only through others,
name it yourself: `omg-pkg add colors`.

## omg.toml

```toml
[package]
name = "shapes"                  # small letters, digits and _, at most 40
version = "1.2.0"
title = "Shapes"                 # for people, where the name is not enough
description = "Areas and outlines of plane figures"
license = "MIT"
website = "https://example.org/shapes"
omg = "0.2"                      # the oldest omg that will do
leave_out = ["tests/large"]      # not in the archive

[needs]
colors = "1.2"
round = { version = "0.3", from = "home" }          # when two sources have one
words = { version = "1.0", path = "../words" }      # here from a directory

[programs]
shapes = "main.omg"
tiny-shapes = { file = "tiny.omg", raw = true }     # built with --raw

[sources]
home = { url = "https://example.org/omg", key = "RWT..." }
```

Everything may be left out that you do not need; a project that nobody
else uses can do without `[package]`. A key that `omg-pkg` does not know
is an error, so that a slip of the pen does not go unnoticed.

An archive holds all files of the directory except hidden ones,
`packages/`, `omg.lock` and what `leave_out` names. File names have to
be good on every system, so they are in ASCII, no part of them has more
than 56 characters, and no two differ only in capital letters. A file
with a secret key of `signify` in it is refused.

## Installing programs

```sh
omg-pkg search clock
omg-pkg install bigclock         # or: install bigclock@1.2, install ./bigclock
omg-pkg installed
omg-pkg upgrade
omg-pkg uninstall bigclock
```

Packages are source. `install` fetches the package with everything it
needs, builds its programs on your computer, and puts them into
`~/.local/bin`. **Nothing in a package runs while it is installed.** The
programs themselves can do everything that you can, as any program can:
install from people you trust.

A package can bring more than programs, in a directory `share/`:

| In the package | It goes to `~/.local/share/` |
| -------------- | ----------------- |
| `share/shapes/...` | data of the program; it finds them from `executable_path()`, in `../share/shapes` |
| `share/applications/shapes.desktop` | so that the desktop shows the program. `Exec=shapes %f` is written with the whole path when it is installed |
| `share/icons/...`, `share/man/...` | files that are called like the package or one of its programs. A PNG in `share/icons/hicolor/128x128/apps/` is also what people see before they install it |

`omg-pkg` keeps a list of what it put where. It never replaces a file
that something else put there. When you changed an installed file, an
upgrade keeps yours beside the new one as `NAME.before`, and `uninstall`
leaves it. If the computer goes off in the middle of an upgrade, the next
`omg-pkg install`, `upgrade` or `installed` finishes it.

[A window](../tools/apps/software/README.md) does the same for whoever
prefers one: `tools/apps/software`.

A program that would come before another one with the same name in `PATH`
is only installed with `--instead`. With `--prefix DIR`, `install`,
`uninstall`, `upgrade` and `installed` work on `DIR/bin` and `DIR/share`
instead. On Windows the place is `%LOCALAPPDATA%\omg`.

### For everybody on the computer

```sh
omg-pkg install --everybody shapes      # also uninstall, upgrade, installed
omg-pkg source add --everybody school https://example.org/omg
```

That is `/opt/bin` and `/opt/share` on OMG OS, and `/usr/local` on other
systems but Windows, which has no such place. On OMG OS those who may
change the system can do it, and are asked for their password. Elsewhere
only root can: `sudo omg-pkg install --everybody shapes`, which then looks
into the sources of root and those that everybody knows, in
`/etc/omg/packages.toml`.

`omg-pkg` fetches the package as you, and only what has to be done as root
is done as root: it checks the signature and the hashes again, and lets a
user without any rights build the programs
([ADR 46](adr/0046-programs-for-everybody.md)). So a package has to come
from a source; a directory of yours will not do.

Whoever may change the system can bring these programs up to date, also
without knowing their source. Adding a source for everybody only means
that everybody finds it there when they want to install something.

## Running a source

A source is a directory with a signed list and the archives. Any web
server can hand it out, and so can a disk that several people reach.

```sh
omg-pkg source new ~/omg-source home       # makes a key, too
cd shapes
omg-pkg publish ~/omg-source
rsync -a ~/omg-source/ web:/srv/omg/       # or however you copy files
```

`publish` packs the package, tries out whether it can be built from what
is in the source, and adds it to the list. So everything that a package
needs has to be in the same source, and has to be there first. What was
published stays as it is; a change needs a new version. When one turned
out bad, nobody new gets it after

```sh
omg-pkg withdraw ~/omg-source shapes 1.2.0 "loses files"
```

while projects whose `omg.lock` names it still do.

`publish` also takes the picture of the program out of the package, for
the [window](../tools/apps/software/README.md) in which people choose. It
is a file in `icons/`, called by its SHA-256, and the signed list says
which one belongs to which package. It has to be a PNG in `share/icons/`
with at most 512 pixels on each side and 64 KB; of several, the smallest
with 96 pixels or more is taken. If your source is from before `omg-pkg`
did this, publish the same version once more, and it gets its picture.
The window fetches the pictures of all programs of a source, so the
source does not learn at which ones somebody looks.

### Keys

`source new` makes a pair of keys. The public one is `key.pub` in the
source. The secret one is a file in `~/.config/omg/keys`, which only you
can read. **Whoever has it can give your users any program; if you lose
it, all of them have to add the source again.** Keep a copy somewhere
else, and never put it into the source.

When somebody adds your source, `omg-pkg` takes the public key from it
and shows it; tell them the key in another way, so that they can compare.
They can also give it themselves with `--key`, and over plain `http` they
must. After that every list has to be signed with it.

A source that is added with `https://` stays there: when the server says
that a file is now at an address without `https`, it is not fetched.
Certificates are checked like in the browser of OMG. A school or a company
with a certificate authority of its own puts its certificate into
`/etc/ca.pem`, or names a file in the variable `SSL_CERT_FILE`.

The files have the format of OpenBSD's `signify`, so the check can be
done without `omg-pkg`:

```sh
signify -V -e -p key.pub -x packages.signed -m packages.toml
sha256sum packages/*.tar.gz                # and compare with packages.toml
```

### What this protects from

| Somebody who | can | cannot |
| ------------ | --- | ------ |
| controls the connection or the web server | keep you from getting anything, or hold back a newer list; `omg-pkg source list` shows of when yours is | change a package, a picture or the list, or go back to a list that is older than the last one you saw |
| runs another source that you know | offer a package of the same name; then you are asked which one you mean | slip it into a project that uses yours, or bring a new version of a program that came from yours |
| wrote a package | run anything once you run the program or import the module | do anything while it is fetched, unpacked, built or installed, or get a file into a program that only root can read, when root installs it for everybody |
| has the secret key | everything | change what is in your `omg.lock`: the hashes there are checked, too |

What `omg` itself does with hostile source has been looked for with a
[fuzzer](../tests/fuzz/README.md), but nobody outside this project has
reviewed it, nor `omg-pkg`.
