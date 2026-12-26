# bis.sh GAME SEED LO HI : the frame in which the clocks part
cd /tmp/w/cb; lo=$3; hi=$4
last() { bash tr.sh $1 $2 $((70224*$3)) 70224 >/dev/null; python3 -I off.py | grep -o "\.\.\. .*" ; }
base=$(last $1 $2 $lo | grep -o ":[+-][0-9]*"); echo "base $lo $base"
while [ $((hi-lo)) -gt 1 ]; do m=$(((lo+hi)/2)); o=$(last $1 $2 $m | grep -o ":[+-][0-9]*"); if [ "$o" = "$base" ]; then lo=$m; else hi=$m; fi; done
bash tr.sh $1 $2 $((70224*lo)) 140448 >/dev/null; echo "frame $lo"; python3 -I off.py
