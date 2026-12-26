cd /tmp/os/storm
for k in $(seq $2 $3); do for j in a b c; do timeout 200 python3 -I run.py $1.img $1.$k$j.log > $1.$k$j.out 2>&1 & done; wait; done
