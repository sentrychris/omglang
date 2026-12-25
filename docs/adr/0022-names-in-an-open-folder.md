# 22. A path can be a name in a folder that is open

2026-12-25. Accepted.

## Context

A path is looked up again by every call. A program that goes through the
folders of somebody else looks whether `a/b` is a folder and then removes
`a/b/c`. In between, `a/b` can become a link to `/etc`. That matters for
what runs as root on OMG OS: `rm -r` in `/tmp`, `chown -R`, the login
service that makes a home directory, the installer.

Systems have calls for this which start from an open folder: `openat`,
`unlinkat` and others. OMG had none of them.

## Decision

Every builtin that takes the path of a file also takes `[folder, name]`.
The folder comes from `open_dir`, one new builtin, and is closed with
`file_close`.

- **The name is one name.** Not `a/b`, not `..`, not empty. So nobody has
  to think about what lies between the folder and the file. `"."` is the
  folder itself, for `read_dir`, `file_info` and `chmod`.
- **A link of that name is never followed**, except by
  `file_info(..., true)`, which asks for that. In C the caller has to
  think of a flag for each call, and forgetting one is the mistake that
  all of this is about.
- **There is no new way for programs that do not need it.** A path that is
  a text means what it always did.

**Linux and OMG OS**: the calls of the system. For `chmod` that leaves
links alone Linux has one only since 6.6; before, the file is held with
`O_PATH` and changed through `/proc/self/fd`.

**macOS**: the same calls, through C.

**Windows** has no such calls that are documented for programs. There the
folder is opened so that nobody can rename or remove it or a folder that
it is in, and its path, as Windows gives it, holds until it is closed.

**JavaScript**: Node has nothing for it. On Linux a path below
`/proc/self/fd/N` does it. On macOS and Windows it is only the path, and
that is what the documentation says.

## Why not something else

- **New builtins, `open_at`, `remove_at` ...** There are 18 calls that take
  a path, and a second one of each to learn, to write four times and to
  keep the same.
- **A path that starts with a handle, as a text** (`"@5/name"`). Every
  program that takes a path from outside would have to refuse it.
- **An object with methods.** The builtins of the language are procs that
  take values, and a class in the library would still need calls below it.

## What follows

- `remove_tree` of `std/files` goes this way. An attacker that swapped a
  folder with a link as fast as it could (over half a million times in 9
  seconds) had the old one remove ten files elsewhere, and the new one
  none.
- The commands in `tools/unix` that go through folders can now do it too.
- A program holds one handle for each folder on the way down.
  `remove_tree` stops at 32 and moves what is deeper to the top first.
