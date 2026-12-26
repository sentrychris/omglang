/home/user/omglang/bin/omg loop.omg $1
echo mgba
for d in sound hblank; do for h in thumb arm; do echo "$d $h:$(./ref2 $(for n in 0 1 2 3 4 5 6 7 8 9 10 11; do echo $d-$h-$n.gba; done))"; done; done
