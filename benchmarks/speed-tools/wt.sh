#!/bin/bash
# wt.sh DIR SUITES...: tests in a copy of the working tree, so that the other can be worked on; the log is DIR.log
d=$1; shift; case "$d" in /tmp/?*) ;; *) echo "$d would be emptied first, so it must lie in /tmp"; exit 2;; esac; rm -rf $d; rm -f $d.sum; mkdir -p $d; cd ${SRC:-/home/user/omglang}
git ls-files -z -co --exclude-standard | sort -zu | tar --null -T - -cf - 2>/dev/null | tar -xf - -C $d
cd $d; git init -q . 2>/dev/null; git add -A >/dev/null 2>&1; git -c user.name=t -c user.email=t@t commit -qm t >/dev/null 2>&1
(time tests/run.sh "$@") > $d.log 2>&1; grep -n '✗\|passed\|failed (' $d.log | tail -20 > $d.sum; echo ended >> $d.sum
