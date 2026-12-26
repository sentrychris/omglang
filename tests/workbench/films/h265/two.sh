#!/bin/bash
# two.sh FOLDER FROM TO [make's other arguments]: ours and the repaired libde265, only the films that differ
d=$1; a=$2; b=$3; shift 3; mkdir -p $d
# libde265 spoils the last picture before new parameter sets: so each part alone
parts() {
  python3 -I - $1 $2 <<'P'
import sys,re
d=open(sys.argv[1],'rb').read()
c=[m.start() for m in re.finditer(rb'\x00\x00\x01\x40\x01',d)]+[len(d)]
for i in range(len(c)-1): open(f'{sys.argv[2]}/p{i}.h265','wb').write(d[c[i]:c[i+1]])
P
  for p in $2/p*.h265; do
    ../work/dump $p $2/o s > $2/l 2>&1 || return 1; rm -f $2/d; ./dec265 -q -o $2/d $p > $2/e 2>&1; [ -f $2/d ] || touch $2/d
    cmp -s $2/o $2/d || python3 -I part.py $2/o $2/d $2/l > $2/p || return 1; rm $p
  done
}
some() {
  t=$(mktemp -d /tmp/hevc/rand/t.XXXX); trap 'rm -rf $t' EXIT; d=$1; shift; k=$1; a=$2; b=$3; shift 3; n=0
  for ((s=a+k; s<=b; s+=4)); do
    timeout 60 ./make $d $s 1 "$@" > $t/m 2>&1 || { echo "$s MAKE $(tail -1 $t/m)"; continue; }
    timeout 60 ../work/dump $d/$s.h265 $t/o s > $t/l 2>&1 || { echo "$s OURS $(tail -1 $t/l)"; continue; }
    rm -f $t/d; timeout 60 ./dec265 -q -o $t/d $d/$s.h265 > $t/e 2>&1; [ -f $t/d ] || touch $t/d
    n=$((n+1)); if cmp -s $t/o $t/d || python3 -I part.py $t/o $t/d $t/l > $t/p; then rm $d/$s.h265; elif parts $d/$s.h265 $t; then rm $d/$s.h265; else echo "$s DIFF $(stat -c %s $t/o $t/d 2>/dev/null| tr '\n' ' ') $(head -c 100 $t/e)"; rm -f $t/p*.h265; fi
  done; echo "$n compared"
}
export -f some parts
for k in 0 1 2 3; do bash -c 'some "$@"' _ $d $k $a $b "$@" & done; wait
