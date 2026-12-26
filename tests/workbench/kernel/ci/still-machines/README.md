# A check that fails now and then: repeat it from a frozen machine

`tests/os-system.sh` takes minutes, and "songs are played" failed in 1 of 36 runs of it.
Frozen just before the check and started again and again on a slow machine, it failed in
6 of 18, each of about half a minute.

1. `disk.sh TREE INSIDE OUT` builds the disk of os-system with a script INSIDE of its own.
   Let that script say `test: ready`, and then repeat the check, saying what is wrong.
2. Give QEMU the disk as a qcow2 file (`qemu-img convert -O qcow2`), not with `snapshot=on`,
   which hides snapshots. When the machine says `test: ready`, write `savevm here` to its
   monitor and wait a moment before `quit`. All its disks must be qcow2 files.
3. `QEMU=./qemu-slow.sh RUN=10 STILL=90 ./again.sh FOLDER NAME SECONDS` starts it from there again
   and again (`-loadvm here`), with the very same devices, and counts how often it goes wrong.
   qemu-slow.sh lets the machine run RUN ms (two digits) and then stand still for STILL ms: a tenth
   of its speed at 10 and 90. Start four of them at once, and it is crowded as well.
4. Do the same with the repaired version, side by side.

Copy the scripts to the computer's own disk first: files here cannot be executed. The words
that again.sh waits for are those of the music player's check: put your own there.
