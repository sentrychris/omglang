# 124. Archives: tar and zip in the library, and what unpacking may never do

2026-12-29. Accepted. `std/tar` is built, `std/zip` is not yet.

## Context

Programs at work take archives apart: packages, backups, uploads, documents (a `.docx` is a zip
file). Whoever made an archive has chosen the names in it, and an archive can come from anybody. A
name such as `../../.ssh/authorized_keys`, or a link to `/etc` and after it a file "below" that link,
has made programs in every language write where they should not. In Python it took until version
3.14 before `tarfile` refused such things without being asked; Go leaves the check to each program.
`tools/lib` has readers of its own for tar and zip, made for packages.

## Decision

**`std/tar` and `std/zip` have the same calls**: `pack(from, to, options)` and
`unpack(source, folder, options)` for whole folders, `entries(source)` for what is in an archive,
`Reader` and `Writer` to go through one entry by entry, with an `Entry` that says the same of both.

**Unpacking writes below its folder and nowhere else.** That is no option, and there is none that
turns it off. In particular

- a name with `..` in it is an error, also where it would stay inside. One that begins with `/`
  counts from the folder;
- nothing is written through a link that came with the archive. Such links are known by their
  numbers on the disk, not by their names, because some disks take `A` and `a` for the same;
- a link that leads out of the folder is an error. `..` may stand only at the beginning of its way,
  and only as often as it has folders above it: behind a name, which can be another link, it could
  mean any place;
- a second name (a hard link) is made only for a file that is below the folder, and not when the
  way to it goes through a link;
- a file that is in the way is removed and replaced, never written into: it can have other names;
- a new file belongs to its owner alone until it is whole, and folders get their rights at the end,
  when it is certain that they are still the same folders;
- the bits that give a program the rights of its owner, devices and pipes do not come out, and
  neither do names that mean something else to Windows (`CON`, `a:b`), there.

`trusted: true` is for archives of one's own, such as backups: links may lead anywhere, rights are
as they were, pipes are made. The rest holds there as well.

**Links that were in the folder before are the user's own**, and are used as anywhere else. The
program that unpacks into a folder decides what is in it.

**An error ends the unpacking**, and what came before it stays. With `wrong`, a proc that is told
of each entry that was refused, the rest is unpacked. A damaged archive and a full disk end it in any
case.

**How much may come out is asked for, not guessed.** An archive of a few KB can hold files of
gigabytes. There is no limit that is right for all, so `most` says it, and the documentation of
`unpack` says to use it for what comes from others. What stands about an entry (names, lists of
holes) has a fixed limit of 1 MB.

**The format that is written is the one of POSIX**, with `pax` headers only where a name or a number
does not fit into the old fields, so that old programs read all that they can. Read are also the
formats of GNU, those with holes in files included, of star and of the time before POSIX. Not
kept: extended attributes, access lists, fractions of a second. An archive in several parts is an
error.

Where programs differ on what a header means, `std/tar` does what GNU tar does: a "file" whose name
ends with `/` is a folder, and what is said to be in it is passed over.

## Consequences

- An archive of somebody who uses `..` in links in the middle of a way, which is legal and rare, has
  to be unpacked with `trusted`.
- A folder into which something was unpacked with `trusted` can have links that lead out of it, and
  what is unpacked there later goes through them.
- `std/tar/place.omg` is the one place where files are made, for both formats. A third format uses
  it as well.
- Compression is a matter of its own: `.tar.gz` is `std/tar` over `std/gzip`.

## How it was tested

Every rule above has its case in `tests/library/tar_test.omg`, on all four back ends. 24,000 random
archives, made of few names, links and `..`, were unpacked in pairs into 12,000 folders: nothing
beside a folder was changed, and none of the 10,568 links in them led out. The listings of 6,000
random archives are those of Python's `tarfile`, and so are those of the test archives of Go,
libarchive and Python, but for differences that are named above or are faults of the other side.
