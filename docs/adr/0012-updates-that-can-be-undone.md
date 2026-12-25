# 12. Updates that can be undone

Accepted, December 2026. Changes how [decision 9](0009-an-installed-disk.md)
uses the first partition and `/bin` and `/usr`.

## Context

Whoever updates a system bets the machine on it. The new kernel may not
start on this processor, the desktop may crash with these settings, and
the power may fail half way. The person in front of it then has a machine
that does not start, and no other one to look up what to do.

## Decision

**A disk has room for two systems, and an update replaces the one that is
not running.** Their files are `/system/1` and `/system/2`. `/bin` and
`/usr` are links to `/system/now/bin` and `/system/now/usr`, and the kernel
resolves `now` to the system that was started. `/etc`, `/home` and
everything else is there once, for both.

What starts them is in the first partition, now 32 MiB: a small program for
a BIOS that chooses, a record of 512 bytes, and two slots, each with one
kernel for a BIOS and one for UEFI. The EFI partition only has the program
that chooses for UEFI. **An update never writes to either of the two that
choose, nor to the EFI partition**, so it cannot break what decides.

**A new system is started once.** The record says which one works, which one
is to be tried, and whether that has been done. The program that chooses
writes down that it tries before it starts the new one. The new one has to
prove itself: the kernel counts down from the start, and starts the machine
again when time runs out, when it panics, or when the first program cannot
run. The proof is given by the system itself: `omg-update`, a service like
others, waits until all services that belong to the system have run for 20
seconds, then says in the record that this one works, and stops the
countdown (`/dev/watchdog`, as on Linux). In every other case the next start
takes the one before.

**The record is written before anything else.** There are two copies, only
the older one is written over, and each has a checksum. The order of an
update is: record that the running system works and nothing is to be tried,
twice; empty the other slot; write files; read all of it back from the disk;
fill the slot; record that it is to be tried. So a cut at any moment leaves
the running system in charge.

**Updates are signed**: ECDSA with P-256 and SHA-256 over a list with the
SHA-256 of every file. A system accepts the keys in `/usr/lib/update-keys`,
which came with it, and in `/etc/update-keys`, which its owner added. It
refuses one that is older than itself unless told otherwise.

**A disk that does not start is repaired from a stick**:
`omg-install --repair`, or the installer's window, puts the system of the stick into the slot that does
not count, and writes what is missing of everything a disk starts from.

## Why not something else

- **One system, and packages replaced one by one**, as most Linux
  distributions do. There is no moment at which the old system is whole
  and the new one is too.
- **Two partitions for files**, as Android and ChromeOS do. Whatever size
  they get is wrong for somebody, and the disk is divided when it is
  installed. Directories take what they need.
- **Snapshots of the filesystem.** OMGFS has none, and the kernels would
  still have to be outside of it.
- **The UEFI firmware's own BootNext.** A BIOS has no such thing, and
  firmware is known to forget its variables.
- **A person who says that it works.** Somebody who sees a black screen
  cannot, and somebody who sees a desktop forgets to.

## Consequences

- An installed disk needs room for two systems, and about 100 MiB more.
- Both systems read the same OMGFS, `/etc` and `/home`. So a new format has
  to come in two steps: first a system that reads both and writes the old
  one, and an update later the system that writes the new one. The same
  goes for files in `/etc`.
- As soon as an update begins, the one before the running system is gone.
- Switching the machine off in the first seconds of a trial counts as a
  failure: the old system comes back, and the update can be tried again
  with `omg-update --back`.
- What cannot be noticed is a kernel that hangs with interrupts turned off:
  the countdown needs the timer. The reset button gets the old system back.
  The watchdog in the chipset would do it alone, and is not used yet.
- The two programs that choose are written twice, once for a BIOS and once
  for UEFI, and have to agree. `tests/run.sh os-boot`, part `choose`, starts
  both with the same records and compares.
- To change one of them on a disk in the field takes `--repair`.
- There is no key of the project yet, so there are no official updates: its
  secret half has to be kept by a person, outside of the repository.
