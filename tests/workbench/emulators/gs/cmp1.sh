cd /tmp/w/gs; NOCH=1 bash m.sh pqn 100 7 0 >/dev/null; for k in p q n; do python3 -I cmp.py 100 $k 6; done
