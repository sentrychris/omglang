# six.sh SEED...: three at a time
for s in "$@"; do echo $s; done | xargs -P 3 -I{} sh -c 'bash /tmp/w/pics/look.sh {} 5 > /tmp/w/pics/l{}'
for s in "$@"; do echo "seed $s: $(sed -n 2p /tmp/w/pics/l$s) of $(grep -c "^[0-9]*: " /tmp/w/pics/s$s/a.txt)"; sed 1,2d /tmp/w/pics/l$s | cut -c1-600;  grep Unc -B1 -A3 /tmp/w/pics/s$s/b.txt; done; true
