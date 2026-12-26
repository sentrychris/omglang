# Redis, nginx and PostgreSQL on OMG OS and on Linux

Ubuntu 24.04's own programs, unmodified, in the same QEMU without KVM: once on OMG OS, once on
Ubuntu's kernel 6.8. The programs are not ours and must not be committed (root.tar.gz, vmlinuz).

    images.sh WORKTREE DIR                 both images; about 10 s
    lin.sh DIR /ABS/LOG redis 1            parts: shellpart redis web sql
    omg.sh DIR /ABS/LOG redis 1
    prof.sh IMG LOG "typed line" "regex of the line to begin at" SECONDS [qemu options]
                                           where the processors of OMG OS are, 25 times a second
    pairs.py IMG LOG.mon PROC...           what the other processor does while one is in PROC

serve.sh does the same work once and prints results without times; linux.txt is what Linux says.
C=1 for one processor (2 is what is used otherwise). `-serial file:` wants an absolute path. One run
varies by some 10 percent, so repeat before believing a small difference, and run nothing beside it.

## Counting instructions

The time of one run varies, the number of instructions does not: that shows a gain of 2 percent, on
a busy computer too. count.c is a plugin for QEMU (gcc -shared -fPIC -O2 -o count.so count.c; it
declares what it needs itself). It counts how often each block of code ran between two moments.

    ocount.sh NAME "/g.sh 60000 get"       60,000 requests to Redis on OMG OS (IMG=image)
    lcount.sh NAME "/g.sh 60000 get"       the same on Linux
    diff.py omg IMG NAME.cnt.1 NAME.cnt.2 60000 30
                                           instructions and calls for each request, the 30 largest procs

The scripts have the paths of the thread that wrote them (/tmp/os/...): change them first.
