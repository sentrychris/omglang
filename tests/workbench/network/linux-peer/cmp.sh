# cmp.sh <tag> <img> <MB> <loss> <dup> <late> <seed>
RUN=$1 unshare -n bash /tmp/os/lx/run.sh $2 $3 $4 $5 $6 $7 > /tmp/os/lx/$1.out 2>&1
grep -a "^big\|relay:\|peer exit\|BAD\|bad\|FAIL\|PANIC" /tmp/os/lx/$1.out | sed "s/^/$1: /"
