# many.sh FROM TO: 100 families each, two at a time
seq $1 $2 | xargs -P 2 -I{} bash -c 'bash /tmp/w/ft/r.sh {} 100 6 > /tmp/w/ft/m{}.txt 2>&1'; for i in $(seq $1 $2); do echo "== $i $(cat /tmp/w/ft/m$i.txt)"; done
