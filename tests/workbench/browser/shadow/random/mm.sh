# mm.sh FROM TO: random pages; for each kind of thing that differs the first line of both
cd /tmp/w/shd/r; (timeout 112 bash many.sh $1 $2 6 > m.txt 2>&1); grep " of " m.txt | tr '\n' ' ';  for s in $(grep -o '^[0-9]*: ' m.txt | tr -d ': '); do echo "== $s"; diff -a o/$s.a o/$s.b | grep '^[<>]' | sort -k1,1 -s | awk '{c[$1]++; if(c[$1]<=1) print}' | cut -c1-230; done
