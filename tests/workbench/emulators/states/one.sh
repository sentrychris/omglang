n=$(basename "$1" .gba); timeout 60 ./mk "$1" /tmp/w/v1/$n.st 300 $2 > $n.m 2>&1; a=$(timeout 60 ./ld "$1" $n.st 2>&1 | tail -1); b=$(timeout 60 ./ld_before "$1" $n.st 2>&1 | tail -1)
echo "$n $(tr '\n' ' ' < $n.m)| $a | $b"; rm -f $n.st $n.m
