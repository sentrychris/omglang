#!/bin/sh
# pictures that change their size, switches, forward keys, no order
cd /tmp/av1/films
[ -s k.y4m ] || ffmpeg -v error -y -f lavfi -i "life=size=160x120:mold=10:rate=10:ratio=0.1:death_color=#C83232:life_color=#00ff00,scale=352:288:flags=bicubic,rotate=0.02*n:fillcolor=gray,trim=duration=2.4" -pix_fmt yuv420p k.y4m
[ -s l.y4m ] || ffmpeg -v error -y -i k.y4m -vf "crop=202:150,trim=end_frame=12" -pix_fmt yuv444p10le -strict -1 l.y4m
[ -s n.y4m ] || ffmpeg -v error -y -i k.y4m -vf "crop=202:150,trim=end_frame=12" -pix_fmt yuv422p10le -strict -1 n.y4m
e() { o=$1; i=$2; shift 2; aomenc -q --ivf --end-usage=q --cq-level=40 --cpu-used=5 "$@" -o $o.ivf $i.y4m >/dev/null 2>&1; }
e z1 k --resize-mode=1 --resize-denominator=12 --resize-kf-denominator=12 --limit=8 &
e z2 k --resize-mode=2 --limit=12 --cpu-used=3 &
e z3 l --resize-mode=2 --limit=10 --profile=1 --bit-depth=10 &
e z4 n --resize-mode=2 --limit=10 --profile=2 --bit-depth=10 &
wait
e z5 k --resize-mode=2 --superres-mode=2 --limit=12 --cpu-used=3 &
e z6 k --superres-mode=2 --limit=12 --cpu-used=2 &
e z7 l --superres-mode=2 --limit=10 --profile=1 --bit-depth=10 &
e z8 k --sframe-dist=4 --sframe-mode=1 --limit=12 --lag-in-frames=0 --error-resilient=1 &
wait
e z9 k --enable-fwd-kf=1 --kf-max-dist=10 --lag-in-frames=19 --limit=24 &
e z10 k --enable-order-hint=0 --limit=8 --lag-in-frames=0 &
e z11 k --reduced-tx-type-set=1 --reduced-reference-set=1 --limit=10 --cpu-used=2 &
e z12 k --enable-dual-filter=1 --sb-size=128 --tile-columns=1 --tile-rows=1 --limit=10 --cpu-used=1 &
wait
e z13 k --mono-chrome=1 --limit=6 --aq-mode=3 --end-usage=cbr --target-bitrate=100 --lag-in-frames=0 --rt &
e z14 k --large-scale-tile=0 --cdf-update-mode=2 --frame-parallel=1 --limit=10 &
e z15 k --enable-chroma-deltaq=1 --enable-qm=1 --limit=10 --cpu-used=2 &
e z16 k --max-partition-size=128 --min-partition-size=4 --enable-rect-partitions=1 --cq-level=10 --limit=6 --cpu-used=1 &
wait
