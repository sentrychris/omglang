#!/bin/bash
# par.sh PYTHON-EDIT : builds v/par/suite with parameters P0.. set from the command line (args 6..)
python3 -I - "$1" <<'P' || exit 1
import sys,re
s=open('/home/user/omglang/tools/gb/gba_core.omg').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a)
    s=s.replace(a,b)
exec(sys.argv[1])
k=sorted(set(re.findall(r'\bP\d\b',s)))
r('alloc tmr_ovf_cyc := 0 ',''.join('alloc %s := 0\n'%x for x in k)+'proc set_p(v) { '+' '.join('%s := v[%d]'%(x,i) for i,x in enumerate(k))+' }\nalloc tmr_ovf_cyc := 0 ')
open('/tmp/w/v/par/tools/gb/gba_core.omg','w').write(s)
u=open('/tmp/w/dbg/suite.omg').read().replace('/home/user/omglang/','/tmp/w/v/par/').replace('    gba.load_rom(rom)\n','    gba.load_rom(rom)\n    alloc ps := []\n    for i in 6..length(args) { append(ps, int(args[i])) }\n    gba.set_p(ps)\n')
open('/tmp/w/v/par/suite.omg','w').write(u); print(k)
P
/tmp/w/tcr/bin/omg --build v/par/suite.omg v/par/suite >/dev/null
