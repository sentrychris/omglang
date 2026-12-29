# 46. Programs for everybody: fetched by a person, checked by root, built by nobody

2026-12-29. Accepted.

## Context

[ADR 11](0011-packages.md) puts installed programs into the home of the
person who wants them. A family or a school wants a program once, for
all. The place for that is `/opt` ([ADR 5](0005-layout-and-start.md)),
which only root can write, and [ADR 10](0010-users-and-logging-in.md) has
a way to become root: the login service, after the person's password.
`admin omg-pkg install --prefix /opt` would do. But then root speaks with
a web server, reads what it answers, and lets the compiler loose on source
code that a stranger wrote, with an `import` of any file that root can
read.

## Decision

**The work is cut in two.** The person's own `omg-pkg` or window does what
needs no rights: it knows their sources and their proxy, speaks with the
network, and puts the list and the archives into their cache. Only then
does a second copy start as root, through the login service. It is told
that cache, the source with its key, and a version.

**Root believes nothing else.** It checks the signature of the list and
the hash of each archive again, with the same code. It keeps the last list
of each source itself, in `/var/cache/omg`, and refuses an older one. So
whoever can change the files of the person cannot change what is
installed, apart from what the password allows anyway.

**A user that nobody is builds the programs.** The compiler runs with a
number that belongs to no user and in a directory of its own. When it is
done root takes the directory back, looks whether the result is an
ordinary file of that user, and copies it into place. An `import` of
`/etc/shadow` is an error like that of any file that is not there.

**What is installed says where it came from.** The record in
`/opt/share/omg-pkg` has the address and the key of the source, as it has
for a person. Everybody may read it. So each person who may change the
system can bring the program up to date, also one who has never heard of
the source. The source is not added for others: that they get a program
does not mean that they want to be offered all the others.
`omg-pkg source add --everybody` does add one, in
`/etc/omg/packages.toml`.

**Only packages from a source** can be installed like this, no directory
of the person: nobody has vouched for that, and nothing could bring it up
to date.

**`--everybody` says all of it**, on a command line. It means `/opt` on
OMG OS and `/usr/local` elsewhere. Who is not root is asked for the
password by `admin`; without the login service only root can use it. The
window asks for the password once and keeps the second copy until it is
closed.

## Why not something else

- **Let the person build, and root copy the result.** The program that all
  others start would be whatever lay in the person's directory at that
  moment. Now it is made from what the source signed.
- **Root fetches, too**, as many package managers do. It works here as
  well when root is who types the command, for a computer without a login
  service. But TLS, HTTP and TOML from strangers are a lot to read with
  all rights, and root does not know the person's proxy.
- **A service that is always there** and installs for whoever asks. It
  would be one more program with all rights, for something that happens
  once a month.
- **Programs in `/usr`.** An update of the system replaces that.

## Consequences

- An installed program can still do everything that the person who starts
  it can do, and now it is started by more people. The window says so when
  a source is added, and the password is the moment to think about it.
- A command in `/opt/bin` comes before one in `~/.local/bin`, and after
  the system's. What a person has installed for themselves under the same
  name is no longer found by it. The window takes the person's own copy
  away when it was the same package.
- On systems other than OMG OS `PATH` is what root has, so whether another
  program is hidden may be judged wrongly there.
