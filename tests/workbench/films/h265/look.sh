#!/bin/bash
# look.sh FILM [N]: samples where the two agree against ours, or neither agrees
f=$1; t=$(mktemp -d /tmp/hevc/rand/t.XXXX); trap 'rm -rf $t' EXIT
timeout 60 ffmpeg -v error -flags unaligned -threads 1 -i $f -autoscale 0 -f rawvideo -fps_mode passthrough -y $t/f.yuv; ../work/dump $f $t/o.yuv >/dev/null; ./dec265 -q -o $t/d.yuv $f >/dev/null 2>&1
wh=$(ffprobe -v error -show_entries stream=width,height,pix_fmt -of csv=p=0 $f|head -1 | tr ',' ' '); echo "== $f $wh"; set -- $wh ${2:-12}; n=1
python3 -I - $t/o.yuv $t/f.yuv $t/d.yuv $1 $2 $4 $3 <<'P'
import sys,os
a,b,c=[open(p,'rb').read() if os.path.exists(p) else b'' for p in sys.argv[1:4]]
w,h,m=map(int,sys.argv[4:7]); n=1 if sys.argv[7] in('yuv420p','yuvj420p') else 2
fs=w*h*3//2*n
k=0
for i in range(0,len(a),n):
    x,y,z=a[i:i+n],b[i:i+n],c[i:i+n]
    if (y and x!=y) and (z and x!=z):
        f,o=divmod(i,fs); o//=n
        if o<w*h: p=('Y',o%w,o//w)
        else: o-=w*h; q=w*h//4; p=('UV'[o//q],o%q%(w//2),o%q//(w//2))
        print(f,p,'ours',x.hex(),'ffmpeg',y.hex(),'de265',z.hex()); k+=1
        if k>=m: break
P
