# 15. Encrypted disks are LUKS2, and the kernel only knows keys

Accepted, December 2026. Adds to how [decision 9](0009-an-installed-disk.md)
and [decision 12](0012-updates-that-can-be-undone.md) lay out a disk.

## Context

Whoever takes the disk out of a computer, or starts the computer from a
stick, can read everything on it. A password at the login screen does not
change that. So the files have to be encrypted, and then something has to
ask for the password before there are any files to ask with.

We are not cryptographers. The fewer decisions are ours, the better.

## Decision

**The third partition is LUKS2**, the format of Linux, with the ciphers
that `cryptsetup` picks by itself: AES-256 in the mode XTS for the sectors,
Argon2id for the passwords. Its first 16 MiB are the header, and behind it
is the same OMGFS as on any other disk. `cryptsetup` opens our disks, and
we open what it makes with these ciphers. As many bytes are encrypted
together as a sector of the disk has, 512 or 4096.

**A disk is encrypted when it is installed, or never.** The installer asks,
and the answer without an answer is no: a forgotten password loses
everything, and nobody should get that by pushing Enter. There can be
eight passwords. `omg-disk` changes them, and draws a recovery key, which
is one more password with 128 random bits.

**The kernel only knows keys.** It has AES and nothing else of this:
`/dev/crypt` takes a partition, a first sector and a key, and gives
`/dev/crypt0`, a disk like any other. The header, JSON, Argon2id, the
passwords and the screen are the business of programs.

**The program that asks is on a small filesystem of its own**, `unlock.img`,
in the slot of each system beside its kernel. When the kernel finds LUKS
where its files should be, it takes that one into memory and runs its
`/bin/init`. That asks, hands over the key and ends, and then the real
`/bin/init` starts. The image comes with the system, so an update replaces
it and is tried with it. An update without one is refused on such a disk.

**It types like the desktop.** The keyboard is noted in the header, where
anybody can read it, and the layouts are those of the window server. A
password that this keyboard cannot write is refused when it is chosen. The
language in which the screen asks is noted there too.

## What it protects from, and what not

It protects the files of a computer that is switched off from somebody who
gets the disk. It does **not** protect from:

- **Somebody who comes twice.** The kernel and the program that asks are
  not encrypted, and nothing checks them: there is no Secure Boot. Who
  changes them can have the password sent to them.
- **Somebody who writes to the disk.** XTS hides what is in a sector and
  does not notice a change. A sector can also be put back as it was.
- **Somebody at a computer that runs.** The key is in memory until the
  machine is switched off, also while the screen is locked. Then the
  kernel writes over it, and over the memory of every program that had a
  disk or `/dev/crypt` open, when that ends. What was typed can still be
  in the memory of the window that it was typed into.
- **A password that can be guessed.** One try costs about two seconds on
  the computer where it was chosen, and 64 MiB, or an eighth of its memory
  if that is less. Somebody with many computers can make many tries. Eight
  characters are the least that is accepted, not what is enough.

Anybody can see that the disk is encrypted, how many passwords there are,
and which sectors have been written since a time that they saw it before.

## What was checked, and what not

**Nobody outside the project has reviewed this code.** What we did:

| Part | Checked against |
| ---- | --------------- |
| BLAKE2b (`tools/lib/blake2b.omg`) | the example in RFC 7693 |
| Argon2id (`tools/lib/argon2.omg`) | the test vector in RFC 9106, and values of the reference program `argon2` |
| AES-256-XTS for programs (`tools/lib/xts.omg`) | vector 10 of IEEE 1619, and OpenSSL |
| AES-256-XTS in the kernel, both ways (`tools/os/kernel/aes.omg`) | the one above, with random sectors, in both directions |
| PBKDF2 and SHA-256 in the header | cryptsetup 2.7.0, which refuses a wrong digest |
| The format | cryptsetup 2.7.0 opens what we make, and we open what it makes. A Linux kernel 6.8 has read every byte of the files on a disk that OMG OS had run from, and what it wrote was read here (by hand, December 2026) |

`tests/run.sh os` repeats all but the last. The boot tests start encrypted
disks in QEMU. None of it has run on a real computer.

In the kernel nothing depends on the key in how long it takes or where in
memory it looks: it has the processor's instructions, or a way without
tables. The AES of programs does use tables, and Argon2id looks where the
password tells it to, which is how it is defined. In theory another user of
the same computer could learn something from how long that takes, in the
seconds in which a disk is installed or gets a new password.

## Why not something else

- **A format of our own** would be smaller: the header is 16 MiB, and has
  JSON in it. But then nobody could get at their files without OMG OS, and
  nobody else's program could tell us that ours is wrong.
- **Encrypting files instead of the disk**, each person's with their own
  password. That leaves names, sizes, `/etc` and logs readable, or has to
  deal with each of them.
- **The login password.** The disk is opened before it is known who uses
  the computer, and it has to be possible to have two people on it.
- **The kernel asks.** It would need fonts, layouts and Argon2id, in raw
  mode, where a mistake is a hole in the system.
- **An encrypted disk without LUKS's header**, or with the key in a chip
  (TPM). The first cannot have two passwords, the second needs measured
  starts, which do not exist here.

## Consequences

- An installed disk with encryption needs 16 MiB more, and a slot has one
  more part, at its sector 8,192. That is fixed for all disks that are out
  there, as the rest of the slot is.
- `unlock.img` is at most 4 MiB, because it is read into memory whole.
- With the processor's instructions the kernel encrypts more than 1,000 MB
  in a second and decrypts 2,000 (measured on a cloud machine, one core, as
  a program on Linux). Without them it is 42 and 30, which one notices.
- Starting takes about two seconds longer, after the password.
- An encrypted disk that is not the system's can only be opened with
  `/dev/crypt` by hand. The desktop does not ask for its password yet.
- To encrypt a disk that has files on it, install again and copy them back.
