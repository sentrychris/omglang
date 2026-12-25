# 24. The disk of OMG OS is a tree of blocks that are never overwritten

2026-12-25. Accepted. The format itself is described in
[`tools/os/OMGFS.md`](../../tools/os/OMGFS.md).

## Context

OMGFS 2 keeps one table with 128 bytes for every file, reads all of it when the
machine starts, and has two copies of it on the disk. That is small, and it never
lost a file in a power cut. But the table makes limits that a system in daily use
runs into:

- A name has at most 63 bytes, which is 21 Chinese characters. Linux has 255.
- A disk holds at most 32,000 files. A checkout of one large project has more.
- A file has at most 1 GiB, and the list of its blocks is in memory while it is open.
- Starting takes longer with every file, because everything is checked.
- What is *in* the files has no checksums. A disk that returns something wrong is
  believed.
- Nothing can be added: no attributes, no other times, no user numbers above 65535.

After the first release a new format means converting people's disks. So the time for
it is now.

## Decision

1. **One tree for everything.** Files, names, where their contents are, and later
   things are *items* with a key (which file, what kind of item, where in it). They
   lie sorted in blocks of 4 KiB, with a tree of such blocks above them. Whatever
   belongs to a file is close together, and finding something takes three or four
   blocks on a disk with millions of files.
2. **No block that is in use is overwritten.** A change goes to free blocks: the
   contents, the blocks of the tree that lead there, and at the end one block that
   says where the tree begins. Until that one is whole on the disk, the state before
   counts. This is how OMGFS 2 works too, and why it needs no journal.
3. **Changes are collected for a second or two and become permanent together**, as
   before. `fsync` ends the collecting at once.
4. **Every block has a checksum, and it is kept where the block is referred to**, not
   only in the block. So a write that the disk has lost is noticed as well, not only
   damage. That goes for the contents of files too.
5. **Free blocks are kept as bits, in groups of 128 MiB**, each group in two places
   that take turns. They are read when they are needed. So starting takes the same
   time however full the disk is.
6. **A version, and three sets of flags for additions**: those that older systems can
   ignore, those with which they may only read, and those with which they must leave
   the disk alone. Items of an unknown kind and longer records are allowed from the
   beginning.
7. **After an error of the disk the system goes on from the last commit.** When the disk
   refuses to take one, all that was changed since the one before is given up, `fsync`
   and `close` of the files concerned say so, and the state that was not taken is written
   over. Only a disk that refuses four in a row is not written to any more. Before,
   one refusal was the end of all writing until a restart, although most are the
   only one: a cable that somebody touched, a sector that the disk then replaces.
8. **A disk with OMGFS 2 is refused, with a message that says why, and never written
   to.** No release has had that format, so nothing converts it.
9. **The checker is a program outside of the kernel** (`tools/os/image.omg check`)
   with code of its own. It reads the whole tree and compares it with the bits and
   the numbers. The tests use it after every power cut.

## Why not something else

- **ext4 or FAT for the main disk.** ext4 has a journal, block groups, extent trees,
  hashed directories and twenty years of flags; writing it safely is more work than
  this, and reading it wrongly damages disks of other systems. OMG OS is also there
  to show how such a thing is put together. FAT has no owners and does not survive
  power cuts.
- **A larger table (OMGFS 2 with longer entries).** It only moves the limits: with a
  million files the table would be 300 MB in memory.
- **A tree with a journal, whose blocks are overwritten.** Everything is written
  twice, and the checksum in the parent (4) is not possible.
- **Free space in the tree itself, as btrfs has it.** Taking a block for the tree
  changes the tree then. Bits at fixed places avoid that circle.
- **Reference counts for snapshots.** Nobody has asked for snapshots. Updates that can
  be undone have two directories for that. They would be a flag of the last kind in 6.

## Consequences

- Names of 255 bytes, 2^48 files, disks of up to 55 TiB.
- The kernel keeps the parts of the tree that are used in memory, not all of it. So
  looking something up can wait for the disk, and everything that does it has to hold
  the lock of the filesystem.
- A changed byte costs a new copy of three or four blocks of the tree at the next
  commit. Collecting changes makes that small, except for programs that call `fsync`
  after every line.
- A full disk needs a few free blocks for deleting something. They are held back.
- Checksums cost time for every block that is read or written: half a microsecond
  with the processor's instruction for them, four without.
- Speed against OMGFS 2, measured on 2026-12-25 with `benchmarks/os/filebench.omg`,
  8,000 files on a disk of 200 MiB, both kernels in QEMU without KVM at the same time
  (microseconds for one; real machines have not been measured):

  | | OMGFS 2 | OMGFS 3 |
  | - | -: | -: |
  | make a file of 100 bytes | 421 | 140 |
  | make a file of 6000 bytes | 503 | 544 |
  | `stat` | 27 | 32 |
  | list a directory, for each name | 13 | 5 |
  | read 100 bytes from the disk | 338 | 122 |
  | read 6000 bytes from memory | 419 | 55 |
  | rename | 57 | 89 |
  | remove | 36 | 90 |
  | write 1 MiB of a large file | 13,498 | 21,766 |
  | read 1 MiB from the disk | 12,192 | 16,503 |
  | write a line and `fsync` | 665 | 1,562 |

  An emulated processor has to compute the checksums with a table, which is most of
  the difference for large files. An `fsync` writes five times instead of four, and
  waits as often (twice) for the disk to have it.
