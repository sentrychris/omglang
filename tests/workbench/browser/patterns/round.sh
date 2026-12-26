# round.sh SEED N NSOUP [LINES]
cd /tmp/w/rx; for i in 1 2; do python3 gen.py r$i $(($1*10+i)) $2 ok; python3 gen.py s$i $(($1*10+i+5)) $3 soup; done
for i in r1 r2 s1 s2; do bash two.sh $i ${5:-6000} ${6:-12000} ${4:-6} > $i.d & done; wait; for i in r1 r2 s1 s2; do cat $i.d; done
