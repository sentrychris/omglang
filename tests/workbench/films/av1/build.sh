#!/bin/sh
# puts the parts together
cd /tmp/av1/part
out=/tmp/w/av1/tools/video/av1.omg
cat 1.omg > $out
printf '\n# --- where the chances of each question stand -------------------------------------------\n\n' >> $out
cat ../gen/places.txt >> $out
printf '\n' >> $out
cat 2.omg 3.omg 4.omg 6.omg 5.omg >> $out
