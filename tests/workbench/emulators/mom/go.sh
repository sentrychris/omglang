cd /home/user/omglang; bin/omg --build tests/gb/moments.omg /tmp/w/mom/m | tail -1; cd /tmp/w/mom
diff() { command diff "$@" | head -4; }
for h in ${H:-whole}; do ( S=$(date +%s%N); timeout 100 ./m $h > $h.txt; echo "$h $(( ($(date +%s%N)-S)/1000000 )) ms" ) & done; wait; wc -l whole.txt; diff whole.txt steps.txt | head -${1:-6} | cut -c1-200; diff whole.txt saved.txt | head -${1:-6}| cut -c1-200
