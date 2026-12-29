# OMGFS 3

The format of the disks of OMG OS, for whoever writes a program that reads or
checks one. Why it is like this is in
[decision 24](../../docs/adr/0024-filesystem.md). The kernel's code for it is
[`fstree.omg`](kernel/fstree.omg) (the tree), [`fsfree.omg`](kernel/fsfree.omg) (free
blocks), [`fsents.omg`](kernel/fsents.omg) (files, directories and names),
[`fsdisk.omg`](kernel/fsdisk.omg) (states, mounting) and
[`files.omg`](kernel/files.omg) (contents). [`omgfs.omg`](omgfs.omg) is another one, for
programs, and `tests/os.sh` has a third that only reads.

All numbers are little-endian. A *block* has 4096 bytes. Blocks are counted from the
start of the filesystem. What is called *zero* here is written as zero, and ignored when
it is read.

## Checksums

CRC-32C (the polynomial of iSCSI and SSE 4.2, reflected, `0x82F63B78`, begun with
all ones and inverted at the end) of a whole block. Where the checksum is in the block
itself, its four bytes count as zero.

## Where Things Are

| Blocks | What |
| ------ | ---- |
| 0 | The superblock. Written once, when the filesystem is made |
| 1, 2 | The two *states*. Commit number *n* writes block 1 + *n* mod 2 |
| 3 – 15 | Zero |
| 16 on | The descriptors of the groups, twice: SB descriptors-A and descriptors-B. Commit number *n* writes the copy *n* mod 2 |
| after them | The two places for the bits of group 0 |
| 32768 × *g*, and the next one | The two places for the bits of group *g* ≥ 1 |
| the last one | A copy of the superblock |

Everything else is taken when it is needed: blocks of the tree and contents of files.

### Superblock

Its checksum is over the first 508 bytes, so that who starts the machine needs only
one sector.

| At | Bytes | What |
| -- | ----- | ---- |
| 0 | 8 | `OMGFS03` and a zero |
| 8 | 4 | Version: 3 |
| 12 | 4 | Size of a block: 4096 |
| 16 | 8 | Blocks in the filesystem |
| 24 | 16 | Its number, by chance (UUID) |
| 40 | 64 | Its name, UTF-8, filled with zeros |
| 104 | 8 | When it was made: see [Times](#times) |
| 112 | 8 | Additions that everybody can ignore, a bit each |
| 120 | 8 | Additions with which older systems may only read |
| 128 | 8 | Additions with which older systems must leave it alone |
| 136 | 4 | Kind of checksums: 1, CRC-32C |
| 140 | 4 | Blocks in a group: 32768 |
| 144 | 8 | First block of descriptors A |
| 152 | 8 | First block of descriptors B |
| 160 | 4 | Blocks in each copy of the descriptors. At most 895, which is enough for 55 TiB |
| 164 | 4 | Zero |
| 168 | 8 | Key for the hash of names, by chance |
| 508 | 4 | Checksum |

No addition has been given a bit so far. Who finds one that they do not know in the
second set mounts only for reading, and in the third set not at all.

### State

What the newest whole one says is the filesystem. It is written after everything that it
leads to is on the disk, and it is on the disk before anything that it no longer leads to
is used again.

| At | Bytes | What |
| -- | ----- | ---- |
| 0 | 8 | `OMGSTATE` |
| 8 | 8 | Number of this commit, 1 more than that of the one before |
| 16 | 8 | The first 8 bytes of the filesystem's number |
| 24 | 8 | Block with the root of the tree |
| 32 | 4 | Its checksum |
| 36 | 4 | Levels of the tree: 1 if the root is a leaf |
| 40 | 8 | The number that the next new file gets: at least 16, less than 2^48. None is ever used twice |
| 48 | 8 | Free blocks |
| 56 | 8 | Files, links and others that are not directories. Those without a name do not count |
| 64 | 8 | Directories, the root counted. Those without a name do not count |
| 72 | 8 | When this was written |
| 80 | 8 | Bit 0: something damaged was met, the checker ([`fsck`](check/README.md)) should look. It takes the bit away when everything is whole |
| 512 | 4 each | Checksums of the blocks of this copy of the descriptors |
| 4092 | 4 | Checksum |

If the newest state is whole but something that it leads to is not, the disk is damaged.
The state before may lead to blocks that have been used again. The checksums tell where
that is so, and one may read what is left, but not write.

When the disk refuses a commit, the state may be on it or not. Before anything that it
leads to is used for something else, its block has to be written over with zeros, and that
has to be on the disk. The kernel does this and goes on from the commit before.

### Groups

A group is 32768 blocks, 128 MiB; the last one may be shorter, but not than 64 blocks: a
disk with fewer behind the last whole group does not use them. For each there are 8
bytes in the descriptors:

| At | Bytes | What |
| -- | ----- | ---- |
| 0 | 4 | Checksum of the block with its bits |
| 4 | 2 | How many of its blocks are free |
| 6 | 2 | Bit 0: which of the two places has its bits. Bit 1: neither has yet |

A bit is 1 when the block is in use, the lowest bit of the first byte for the first block.
Bits behind the end of the filesystem are 1. The places for the bits, the superblocks,
states and descriptors are in use. A new filesystem has bit 1 in the descriptors: in such a
group nothing else is in use, its bits are not on the disk, and their checksum is 0. So a
large disk is ready at once. A commit writes the bits of a group that has changed to
the place that does not count, and a descriptor that says that it does now.

## The Tree

Everything about files is an *item*: a key and up to 2004 bytes. The key is two numbers of
8 bytes, the number of a *file* (or directory), and a *place*, whose highest byte is the kind
of the item. Items are sorted by both as unsigned numbers, and no two have the same key.

They are in blocks. Each begins with 40 bytes:

| At | Bytes | What |
| -- | ----- | ---- |
| 0 | 4 | `OMGN` |
| 4 | 4 | Checksum. The block above has it too, or the state |
| 8 | 8 | The number of this block |
| 16 | 8 | The commit that wrote it |
| 24 | 4 | The first 4 bytes of the filesystem's number |
| 28 | 1 | Level: 0 for a leaf |
| 29 | 1 | Zero |
| 30 | 2 | How many entries follow |
| 32 | 2 | Leaf: where the lowest byte of the items' contents is |
| 34 | 2 | Leaf: how many bytes are free, also between the contents |
| 36 | 4 | Zero |

**A leaf** has 24 bytes for every item, sorted by key: file (8), place (8), where in the
block its contents are (2), how many bytes they have (2), zero (4). The contents are in
any order at the end of the block, and may have gaps.

**A block above** has 32 bytes for every block below, at most 126: a key (16), the block
(8), its checksum (4), zero (4). All keys in the block below are at least that key and less
than the next one. The first key of a block does not count: whatever is smaller than the
second one is below the first.

Only a root that is a leaf can be without entries.

## Items

| Kind | Name | The rest of the place | Contents |
| ---- | ---- | --------------------- | -------- |
| 1 | File | 0 | What is known about it, see below |
| 2 | Small | 0 | All that is in the file, exactly as long as the file is. Only for files of up to 2004 bytes that have no kind 3. We make it for up to 1024 |
| 3 | Stretch | Block of the file it begins at | Where a stretch of the file is: the first block (8), flags (4), how many blocks (4), and a checksum (4) for each. Flags are 0. At most 256 blocks, and none reaches over a multiple of 256 blocks of the file |
| 4 | Name | Hash of the name | Something in this directory: its number (8), its type (1), length of its name (1), the name |
| 5 | Attribute | Hash of its name and part | A part of an extended attribute: length of its name (1), which part it is, from 0 (1), how much of the value is here (2), the name, that much of the value |
| 6 | Second name | Hash of directory and place | One more name of this file: the directory (8), and the place of the name there (8) |
| 7 | Unfinished | A file's number | Of file 0. The file has no name any more, and is to be removed |

What a stretch does not cover, up to the size of the file, are zeros, and so is all of a
file with neither of the two. A longer stretch means that fewer items are read, a shorter
one that less is written when one block changes: we end them at multiples of 128 blocks.
Kinds that somebody does not know belong to the file and go with it.

### What Is Known About a File

144 bytes. A later version may add to the end.

| At | Bytes | What |
| -- | ----- | ---- |
| 0 | 4 | Type and permissions, as in `st_mode` |
| 4 | 4 | How many names it has; for a directory 1 |
| 8 | 4 | User |
| 12 | 4 | Group |
| 16 | 8 | Size in bytes. Of a directory: how many names are in it |
| 24 | 8 | Blocks that its contents take |
| 32 | 8 | When its contents were changed |
| 40 | 8 | When anything about it was changed |
| 48 | 8 | When it was used |
| 56 | 8 | When it was made |
| 64 | 8 | The directory that has its name; for the root itself |
| 72 | 8 | The place of the name there |
| 80 | 8 | Number of a device |
| 88 | 8 | Flags: 0 |
| 96 | 48 | Zero |

The root directory is number 1. Numbers below 16 are kept for the filesystem.

A file with several names has all but one of them as items of kind 6.

What a symbolic link leads to is its contents.

### Names

A name has 1 to 255 bytes, any but `/` and zero, and is not `.` or `..`. Its place is the
hash shifted by 4 bits, plus a number from 0 to 15 that keeps those with the same hash
apart; the kernel takes the first that is free, and who looks for a name looks at all of them.

The hash is the lower 52 bits of HalfSipHash-1-3 with 64 bits of result, under the key in the
superblock. Nobody who does not know the key can make up names that all have the same one.

The type is that of `getdents64`: 4 a directory, 8 a file, 10 a link, 12 a socket, 1 a
pipe.

For a second name (kind 6), what is hashed are the 16 bytes of its contents.

### Attributes

The names of extended attributes have 1 to 255 bytes, any but zero, and begin with `user.`,
`trusted.` or `security.` when programs make them. A value has up to 16384 bytes, and all
names of one file together, each with a zero, up to 65536. The kernel makes no more than
524288 bytes of items for the attributes of one file.

What does not fit in one item is in several. Each has the whole name and its own number. An
item of 2004 bytes, the most that there can be, has another one after it, which may be
without any of the value. An item that is shorter is the last.

The place is made as for names. For part 0 the name is hashed, for the others the name and
one more byte, the number of the part.

### Times

Seconds since 1970 in the lower 34 bits, and nanoseconds above.

When a file was used can be older on the disk than what programs saw last: we write that
only together with something else, and when the volume is unmounted.

## Removing a File

When its last name goes, a file gets an item of kind 7. If a program still has it open, the
rest waits until that is closed. Then its contents and items are removed, in steps if there
are many, and the item of kind 7 with the last of them. So of such a file some items may be
missing. Whoever mounts the filesystem finishes what is left from before.
