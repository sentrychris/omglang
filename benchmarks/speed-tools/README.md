Scripts used while making machine code faster. They are as they were used: they expect the repository in
/home/user/omglang and work in /tmp/w. Change the paths at the top before you use them. nb.sh, mkin.sh and
wt.sh EMPTY the folder that is their first argument.

nb.sh DIR REV BIN: build a commit until its bytes repeat. two.sh A B name:size: count instructions of
benchmarks/runtime with two toolchains (callgrind). conf.sh BIN and arm.sh: the corpus as machine code, and for ARM in
QEMU. eq.sh A B TREE: do two toolchains make the same code? wt.sh DIR SUITES: test suites in a copy. cgfn.py: procs by own
instructions, from callgrind's file. symdiff.py, dis.sh: sizes and code of procs. tm.py: wall time and memory.
