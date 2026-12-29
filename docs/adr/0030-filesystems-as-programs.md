# 30. Filesystems of other systems are programs, which speak FUSE

Accepted, December 2026.

## Context

Whoever puts OMG OS beside Windows or Linux wants to get at the files there.
The kernel reads FAT and exFAT. NTFS and ext4 are several times larger, and
all of their code would run with every right there is, on disks whose contents
somebody else has written. A mistake in it stops the computer or opens it.

## Decision

**The kernel passes questions on to a program, and does not know what NTFS
is.** The program opens `/dev/fuse`, mounts a directory with that descriptor,
and reads from it what others ask: which file has this name, what is in it from
here to there. That is the protocol of Linux, FUSE 7, with the same numbers in
the same places.

**The program that reads the disk has no rights.** `omg-mount` starts it as
nobody, with the disk open for reading. A disk that was made to do harm finds
a program in OMG, which checks every index, and that program may do nothing.

**NTFS and ext4 are only read.** So the kernel can keep every answer, nothing
can be broken on a disk that somebody needs, and the journals only have to be
understood, not written.

**An error, or what is there.** A file that is encrypted, damaged, in the
cloud or packed in a way that we do not know gives an error. It never gives
zeros, which a copy would take for the contents.

**An encrypted disk is opened by the program without rights as well.** Windows
encrypts the disks of new computers by itself, and Ubuntu and Fedora offer it, so
most disks that are worth reading are encrypted. The recovery key or the password
comes from the person every time. It is not stored, because then whoever has the
computer has the disk. It goes over pipes, never through arguments, which every
user can read, and it is in nobody's log. Root's part passes it on and forgets it.
The kernel knows nothing of this: what is behind the key is one more disk to the
program that reads it.

**A program can hang or die**, so nobody waits for it without a way out:
whoever is killed stops waiting, after the program's end every question gives an
error at once, and `umount -f` ends it all.

**Other programs may let their files be changed.** That is for folders of other
computers, where the server has the files and knows how to keep them whole. The
kernel holds nothing back: every change goes to the program before the call that
makes it returns, so an error reaches whoever caused it, and a program that dies
takes nothing with it that somebody believes to be written. Linux can collect
writes in its memory. We do not, and a program that wants to can do so itself.

## Why not something else

- **In the kernel, as FAT is.** FAT is there because the system starts from it
  and because sticks have it. Those are small. ext4 and NTFS with compression and
  a journal would be the largest part of the kernel.
- **A protocol of our own.** It could be smaller. But with that of Linux the
  program can be tried against the real Linux, where every other program knows
  how files have to behave, long before our kernel can do it. And programs for
  other filesystems exist.
- **Copying files with a command, without mounting.** `omg-mount --get` does
  that. But then no program can open such a file.
- **Encrypted disks of Linux in the kernel**, which can do that for our own. It
  knows one cipher and one way to keep a key, those that we write. A disk of
  another system would need all of them there, and LVM.
- **Writing, too.** Microsoft has never described NTFS completely, and the
  people who write to it with other systems took many years. Files can go to
  Windows and Linux on a stick with exFAT, and both can read that. (Since then
  NTFS can be written to, [decision 47](0047-writing-to-disks-of-windows.md).)

## Consequences

- The numbers of FUSE become a promise of the kernel, as its system calls are.
- In the kernel nobody waits for a program with the lock of the filesystem. A
  call that needs an answer notes the question and fails, the lock is given back,
  the task waits, and the call is made again (`tools/os/kernel/fuse.omg`). So a
  call may not have changed anything when it fails, which was the rule before.
- A change is asked for in the same way, but must not happen twice. So the call
  finds the answer when it is made again, and is over with it.
- What a program has said is valid for as long as it says. `omg-mount` says "for
  ever", because nobody else changes what it reads.
- Whatever changes a file has to put right what the kernel remembers of it, in any
  order in which questions and answers can overtake each other. A test makes all
  pairs of calls meet in every order (`tests/os/changes.omg`).
- Every read goes through two programs more. That is slower than FAT; what was
  read once stays in the kernel's memory.
- Somebody who wants another filesystem writes a class with six procs
  (`tools/os/foreign/README.md`), not kernel code.
