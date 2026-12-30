# tr.sh PROGRAM MODE OP: are all steps and places the same for five secrets?
out=""; for k in 0 1 2 3 4; do out="$out $(valgrind --tool=lackey --trace-mem=yes --log-fd=9 ./$1 $2 $3 k$k 9>&1 >/dev/null 2>/dev/null | sed -n '/^I  0010/,$p' | grep -v '^==' | md5sum | cut -c1-8)"; done
n=$(echo $out | tr ' ' '\n' | sort -u | wc -l); echo "$1 $2 $3: $n different ($out)"
