# try.sh PATTERN: the tests that got worse or stay open against the base
cd /home/user/omglang; GB_TEST_OUT=/tmp/w/tn1 CC_FLAGS="-O1" timeout 580 python3 tests/gb/test_roms.py /tmp/roms/gbbundle "$1" | tail -1; python3 - <<'PY'
f=lambda p:{' '.join(l.replace('/tmp/roms/gbbundle/','').split()[:2]) for l in open(p)}
g=lambda p:{' '.join(l.replace('/tmp/roms/gbbundle/','').split()[:2]):' '.join(l.split()[2:]) for l in open(p)}
a=f('/tmp/w/tn1/base.txt'); b=f('/tmp/w/tn1/fails.txt'); G=g('/tmp/w/tn1/fails.txt'); sb={l.strip() for l in open('/tmp/w/sbpass.txt')}
import itertools
w=sorted(b-a); o=sorted(sb&b); print("WORSE",len(w)); [print(" ",x.split("/")[-1],G[x]) for x in w[:14]]; print("OPEN",len(o)); [print(" ",x.split("/")[-1],G[x]) for x in o if "speedchange" not in x][:14]
PY
