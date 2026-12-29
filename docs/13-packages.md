# Packages

A package is a directory with an `omg.toml`. It can hold modules for
other programs to import, programs for people to install, or both. It
comes from one of these places:

- **a Git repository** that everybody can read, on GitHub, GitLab, a
  server of your own or anywhere else. Whoever has one has a package as
  soon as there is an `omg.toml` in it and a tag like `v1.2.0`;
- **a source**: a signed list of packages with their archives, which any
  web server can hand out. A company or a school can
  [run one](#running-a-source), and a source can be open for everybody to
  [send packages to](#in-a-public-list).

A public list for everybody is prepared and not there yet. Until then
there is nothing to search in, unless you know a source, and Git
repositories work without one.

`omg-pkg` ([`tools/pkg/`](../tools/pkg/)) does everything on this page. It
is an ordinary OMG program. In releases after 0.3.0 it lies beside `omg`;
before that, and from the sources, build it:

```sh
omg --build tools/pkg/pkg.omg omg-pkg      # then put it into PATH
omg-pkg --help
```

Why it is made like this is in the decision records
[11](adr/0011-packages.md) and
[81](adr/0081-packages-for-everybody.md).

## Using a package

```sh
omg-pkg new hello --program
cd hello
omg-pkg add https://github.com/ada/shapes
```

(`ada/shapes` is made up; put the address of a real one there.) `add`
writes the package into `omg.toml`, chooses the versions of it and of
everything that it needs, puts them into `packages/`, and writes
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

From a source it is the same with a name. Say once where the source is:

```sh
omg-pkg source add home https://example.org/omg --key RWQ...
omg-pkg search shapes
omg-pkg add shapes
```

| Command | What it does |
| ------- | ------------ |
| `add ADDRESS` | takes the newest version of the package in a Git repository. `https://github.com/ada/shapes` and `github.com/ada/shapes` are the same, and `@1.2` behind it asks for 1.2 or later that fits |
| `add NAME` | the same for a package from a source; `add NAME@1.2` |
| `add --path ../shapes` | uses a package that is a directory of this computer, by a link, so your changes to it count at once (on Windows without the right to make links it is a copy, made anew by `fetch`) |
| `remove NAME` | and what only that one needed |
| `fetch` | makes `packages/` what `omg.lock` says. With `--locked` it is an error when that does not fit `omg.toml`, which is what you want in tests; with `--offline` only what was fetched before is used |
| `update` | raises the versions in `omg.toml` to the newest that need no changes in your program, and names newer ones that may |
| `list` | what is used, and who needs it |
| `show NAME` or `show ADDRESS` | what it says about itself, who made it, what its code can do, and which versions there are |
| `check` | compares every file in `packages/` with the archive, looks whether everything that is imported is also in `[needs]`, and names versions in use that were withdrawn. It ends with 1 when something is wrong, so it is good for tests |

Do not work inside `packages/`. If you did, `omg-pkg` notices and leaves
the directory alone rather than lose what you wrote.

### What it can do

Whenever a package comes in, `omg-pkg` says what its code can do outside
of your program:

```
+ fetcher 1.4.0: its code can use the network and read and write files
```

When a later version can do more than the one before, it says so in
capital letters. A library for colors that CAN NOW start programs is
worth a look before you go on. `omg.lock` keeps what each one can do, so
a change is also seen in a review.

This is not a guess. In OMG only builtins reach the world, and a program
cannot call one without its name standing in the source. `omg-pkg` reads
the package with the compiler's own tokenizer and names everything that
it finds. It can say too much, for code that never runs. **It says what
the code of a package can reach, not whether it is good**: a package that
may use the network can send there whatever you give to it. What a module
of the standard library does for a package counts as done by the package.
What the packages that it needs can do is said of each of them.

Files that the code imports are read, too, whatever they are called. A
package whose code imports files from outside itself, other than the
standard library and what it names in `[needs]`, is refused.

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

**New versions wait three days.** Most packages that were made to do harm
are found out within hours. So `add`, `update`, `install` and `upgrade`
leave a version from a public list alone until it is three days old, as
long as there is an older one that will do, and say so. Name the version
exactly to have it now: `omg-pkg add shapes@1.2.3`. The same goes for what
a package needs: the oldest version that satisfies everybody and has been
out for three days. For that reason a new version has to be higher than
those before it: after 1.3.0 nobody can publish a 1.2.1. Tags in Git
repositories have no date that somebody else vouches for, so nothing
waits there.

**A version stays what it is.** `omg.lock` has the commit and the SHA-256
of the files. When somebody moves the tag `v1.2.0` to another commit
later, projects that have it keep what they had, and `add` and `update`
stop and say that this version is not what it was.

## omg.toml

```toml
[package]
name = "shapes"                  # small letters, digits and _, at most 40
version = "1.2.0"
title = "Shapes"                 # for people, where the name is not enough
description = "Areas and outlines of plane figures"
license = "MIT"
website = "https://example.org/shapes"
repository = "https://github.com/ada/shapes"        # for a public list
author = "RWQ..."                # your key; publish writes it for you
omg = "0.2"                      # the oldest omg that will do
leave_out = ["tests/large"]      # not in the archive

[needs]
colors = "1.2"
round = { version = "0.3", from = "home" }          # when two sources have one
waves = { version = "2.1", git = "https://github.com/ada/waves" }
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
than 56 characters, and no two files or folders differ only in capital
letters. A file
with a secret key of `signify` in it is refused.

## Installing programs

```sh
omg-pkg search clock
omg-pkg install bigclock         # or: install bigclock@1.2, install ./bigclock
omg-pkg install https://github.com/ada/bigclock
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
from a source; a directory of yours or a Git repository will not do.

Whoever may change the system can bring these programs up to date, also
without knowing their source. Adding a source for everybody only means
that everybody finds it there when they want to install something.

## Giving a package to others

```sh
omg-pkg new shapes               # a library; with --program a program
cd shapes
omg --test tests                 # what is in tests/NAME_test.omg
```

Then put it into a Git repository that everybody can read, and give the
version a tag that says the same as `omg.toml`:

```sh
git tag v0.1.0
git push origin main v0.1.0
```

That is all. Now others can say `omg-pkg add` with the address. For the
next version change `version` in `omg.toml`, commit, and make the next
tag. Never move a tag that others may have: they would be told that your
version is not what it was.

What a package needs can be in other Git repositories (`git = "..."`), or
in a source that whoever uses your package has to know as well. It cannot
be a directory of yours.

Only `https://` works, and only what can be read without a password.
`omg-pkg` speaks with the server itself, so nobody needs `git`. Links in
the repository are refused, and repositories inside it (submodules) are
left out.

### In a public list

A list makes your package one that people can find and call by a short
name. It is a source that takes packages from others.

```sh
omg-pkg publish
```

This looks at everything first: whether `omg.toml` says what the package
is for, its license and its `repository`; whether the name is free and not
almost like another one; whether the tests pass, the tag is there, its
files are those that you have here, and everything can be built from it.
If something is wrong, it says what, and nothing has happened.

The first time it makes a key for you, in `~/.config/omg/keys/author.sec`,
and writes the public half into `omg.toml` as `author`. Commit that, move
on to the tag, push, and say `omg-pkg publish` again. **Keep a copy of the
key.** Whoever has it can publish in your name, and without it you have to
ask the keepers of the list to believe that you are you.

At the end it shows an address of the list's web site. Open it and press
the button there: that proposes one small file with your signature, which
says which commit of your repository this version is. A machine looks at
it, and a person at every new name. `-o FILE` writes that file for you to
send in another way.

When a version turned out bad:

```sh
omg-pkg withdraw shapes 1.2.0 "loses files"
```

It works in the same way. Nobody new gets that version then. Projects
whose `omg.lock` names it still do, so that they can be built, and
`omg-pkg check` tells them, as `omg-pkg upgrade` tells whoever has it
installed. A version cannot be deleted or changed.

How a list like this is kept is in
[Keeping a public list](14-keeping-a-list.md).

## Running a source

A source is a directory with a signed list and the archives. Any web
server can hand it out, and so can a disk that several people reach. Here
one person decides what is in it, for instance for a company. For one
that takes packages from everybody see
[Keeping a public list](14-keeping-a-list.md).

```sh
omg-pkg source new ~/omg-source home       # makes a key, too
cd shapes
omg-pkg publish ~/omg-source
rsync -a ~/omg-source/ web:/srv/omg/       # or however you copy files
```

`publish DIR` packs the package, tries out whether it can be built from what
is in the source, and adds it to the list. So everything that a package
needs has to be in the same source, and has to be there first. What was
published stays as it is; a change needs a new version. When one turned
out bad, nobody new gets it after

```sh
omg-pkg withdraw ~/omg-source shapes 1.2.0 "loses files"
```

while projects whose `omg.lock` names it still do, and are told by
`omg-pkg check`.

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

## What this protects from

| Somebody who | can | cannot |
| ------------ | --- | ------ |
| controls the connection or the web server | keep you from getting anything, or hold back a newer list; `omg-pkg source list` shows of when yours is | change a package, a picture or the list, or go back to a list that is older than the last one you saw |
| runs another source that you know | offer a package of the same name; then you are asked which one you mean | slip it into a project that uses yours, or bring a new version of a program that came from yours |
| wrote a package | run anything once you run the program or import the module | do anything while it is fetched, unpacked, built or installed, hide what its code can reach, or get a file into a program that only root can read, when root installs it for everybody |
| takes over the repository of a package, on GitHub for instance | make a new version there. Who adds it by its address gets it | change a version that you have, or get into a public list, where the key of the author has to sign |
| has the key of an author | publish new versions of the packages of that author, which wait three days | change old ones |
| has the key that signs a public list | add packages with new names, leave out others, and give a package to another author; who has it already is told that the author is another one, and gets nothing without `--new-author` | make a new version of a package in the name of its author |
| has the secret key of a source of your own | everything | change what is in your `omg.lock`: the hashes there are checked, too |
| calls a package almost like a known one | do so in a Git repository, or in a source of their own | get it into a public list, unless a keeper lets it through |

A Git repository vouches for itself: the first time you believe whatever
is at the address, over `https`. After that `omg.lock` holds you to it.

What `omg` itself does with hostile source has been looked for with a
[fuzzer](../tests/fuzz/README.md), but nobody outside this project has
reviewed it, nor `omg-pkg`.

## What has been tried

The suites `pkg` and `software` run on Linux, Windows and macOS.
`tests/pkg/web.sh` uses the real internet: it fetches repositories from
GitHub, GitLab, SourceHut and Bitbucket and compares every file with what
`git` gives, and adds, installs and runs packages from a sample list on a
web host. GitHub's page for proposing a file, which `publish` leads to,
has not been used with a real list, because there is none yet.
