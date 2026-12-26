# cmpbig.sh <tag> <img> <MB> <loss> <dup> <late> <seed>: only the big transfers, five times
sed 's/peer.py/big.py/' /tmp/os/lx/run.sh > /tmp/os/lx/runbig.sh
RUN=$1 timeout 170 unshare -n bash /tmp/os/lx/runbig.sh $2 $3 $4 $5 $6 $7 $8 > /tmp/os/lx/$1.out 2>&1
echo "$1: $(grep -a '^big' /tmp/os/lx/$1.out | grep -o '[0-9.]* MB/s\|False' | tr '\n' ' ') $(grep -a relay: /tmp/os/lx/$1.out)"
