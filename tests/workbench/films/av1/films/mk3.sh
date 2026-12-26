#!/bin/sh
# films made with aomenc: stored narrower
ffmpeg -v error -y -f lavfi -i "mandelbrot=size=320x240:rate=5,trim=duration=0.6" -pix_fmt yuv420p m.y4m
ffmpeg -v error -y -f lavfi -i "testsrc2=size=202x130:rate=5,trim=duration=0.6,noise=alls=20:allf=t" -pix_fmt yuv444p10le -strict -1 t.y4m
ffmpeg -v error -y -f lavfi -i "testsrc2=size=402x130:rate=5,trim=duration=0.6,noise=alls=20:allf=t" -pix_fmt yuv420p -strict -1 u.y4m
K="--ivf --kf-max-dist=0 --end-usage=q"
aomenc $K --cq-level=30 --cpu-used=3 --superres-mode=1 --superres-kf-denominator=12 --superres-denominator=12 --enable-cdef=0 --enable-restoration=0 -o s1.ivf m.y4m 2>/dev/null &
aomenc $K --cq-level=30 --cpu-used=1 --superres-mode=1 --superres-kf-denominator=16 --superres-denominator=16 -o s2.ivf m.y4m 2>/dev/null &
aomenc $K --profile=1 --bit-depth=10 --cq-level=30 --cpu-used=1 --superres-mode=1 --superres-kf-denominator=9 --superres-denominator=9 -o s3.ivf t.y4m 2>/dev/null &
aomenc $K --cq-level=30 --cpu-used=1 --superres-mode=2 --tile-columns=1 -o s4.ivf u.y4m 2>/dev/null &
wait
