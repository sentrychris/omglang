cd /tmp/os/storm
img=$1; tag=$2; n=$3
for j in $(seq $n); do timeout 1000 python3 -I run2.py $img $tag$j.log > $tag$j.out 2>&1 & done; wait
