#!/bin/bash
# var.sh NAME GROUPS PYTHON-EDIT : the suite with a changed core (s is its text), built to machine code
n=$1; mkdir -p v/$n/tools/gb v/$n/su; python3 -I - $3 > v/$n/tools/gb/gba_core.omg <<'P' || exit 1
import sys
s=open('/home/user/omglang/tools/gb/gba_core.omg').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a)
    s=s.replace(a,b)
exec(open(sys.argv[1]).read()); exec(open(sys.argv[2]).read()) if len(sys.argv)>2 else 0; sys.stdout.write(s)
P
sed "s#/home/user/omglang/#/tmp/w/v/$n/#" suite_log.omg > v/$n/suite.omg
/tmp/w/tcr/bin/omg --build v/$n/suite.omg v/$n/suite >/dev/null || exit 1
o="$n:"; for k in $2; do v/$n/suite /tmp/roms/mgba/suite.gba $k 900 v/$n/su/$k.ppm v/$n/su/$k.sav > v/$n/log; o="$o $k=$(strings -n 5 v/$n/su/$k.sav | grep -c FAIL)"; done; echo "$o"
