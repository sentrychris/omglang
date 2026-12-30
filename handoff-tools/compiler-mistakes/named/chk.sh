#!/bin/bash
s=$1; T=$2; d=/tmp/w/nmd/k$s; mkdir -p $d; GOOD=1 python3 /tmp/w/kt/named.py $s $d; cd $d; $T/omg --check p.omg > k 2>&1 || echo "$s check: $(head -3 k | cut -c1-300)"; 
# as two programs of one file, and line by line in the interactive mode
$T/omg --build --many list p 2>/dev/null; rm -rf $d; echo chk >> /tmp/w/nmd/count
