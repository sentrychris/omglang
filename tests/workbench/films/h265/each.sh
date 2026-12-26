#!/bin/bash
# each.sh FILM: for each picture as shown, whether ffmpeg and libde265 have it
f=$1; t=$(mktemp -d /tmp/hevc/rand/t.XXXX); trap 'rm -rf $t' EXIT
../work/dump $f $t/o s > $t/l; ffmpeg -v error -flags unaligned -threads 1 -i $f -autoscale 0 -f rawvideo -fps_mode passthrough -y $t/f 2>/dev/null; ./dec265 -q -o $t/d $f >/dev/null 2>&1
python3 -I - $t/o $t/f $t/d $t/l <<'P'
import sys
a,b,c=[open(p,'rb').read() for p in sys.argv[1:4]]; sizes=[int(x) for l in open(sys.argv[4]) if l.startswith('sizes') for x in l.split()[1:]]
p=0
for n in sizes:
    x=a[p:p+n]; print(n, 'ffmpeg' if x in b else '-', 'de265' if x in c else '-'); p+=n
P
