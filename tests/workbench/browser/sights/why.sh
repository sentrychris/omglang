# why.sh SEED...: the first difference, with the last thing done
cd /tmp/w/see; for s in "$@"; do echo "=== $s"; n=$(python3 same.py g/$s.c g/$s.o | sed 's/.*line //'); [ -z "$n" ] && continue; head -$n g/$s.c | grep -v "^  " | tail -${K:-4}; sed -n ${n}p g/$s.c; sed -n ${n}p g/$s.o; done
