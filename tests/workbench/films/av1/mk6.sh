#!/bin/sh
# film grain, other sizes (made with aomenc)
cd /tmp/av1/films
[ -s z.y4m ] || ffmpeg -v error -y -f lavfi -i "testsrc2=size=352x288:rate=10,trim=duration=1" -pix_fmt yuv420p z.y4m
[ -s y.y4m ] || ffmpeg -v error -y -f lavfi -i "testsrc2=size=201x131:rate=10,trim=duration=0.5" -pix_fmt yuv444p10le -strict -1 y.y4m
[ -s x.y4m ] || ffmpeg -v error -y -f lavfi -i "testsrc2=size=201x131:rate=10,trim=duration=0.5" -pix_fmt yuv420p10le -strict -1 x.y4m
[ -s w.y4m ] || ffmpeg -v error -y -f lavfi -i "testsrc2=size=202x131:rate=10,trim=duration=0.5" -pix_fmt yuv422p12le -strict -1 w.y4m
e() { o=$1; i=$2; shift 2; aomenc -q --ivf --end-usage=q --cq-level=40 --cpu-used=5 "$@" -o $o.ivf $i.y4m >/dev/null 2>&1; }
for t in 1 2 3 4 5 6 7 8; do e g$t z --film-grain-test=$t --limit=3 & done; wait
for t in 9 10 11 12 13 14 15 16; do e g$t z --film-grain-test=$t --limit=3 & done; wait
for t in 1 4 7 16; do e gx$t x --film-grain-test=$t --limit=3 --bit-depth=10 & e gy$t y --film-grain-test=$t --limit=2 --profile=1 --bit-depth=10 & e gw$t w --film-grain-test=$t --limit=2 --profile=2 --bit-depth=12 & done; wait
