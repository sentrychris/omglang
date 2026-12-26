# mouse.sh DX DY [click]
cd /tmp/os/wifi/sys
x=$1; y=$2
while [ $x != 0 ] || [ $y != 0 ]; do
  sx=$x; [ $x -gt 100 ] && sx=100; [ $x -lt -100 ] && sx=-100
  sy=$y; [ $y -gt 100 ] && sy=100; [ $y -lt -100 ] && sy=-100
  echo "mouse_move $sx $sy" > mon; x=$((x-sx)); y=$((y-sy)); sleep 0.05
done
if [ "${3:-}" = click ]; then echo "mouse_button 1" > mon; sleep 0.1; echo "mouse_button 0" > mon; fi
