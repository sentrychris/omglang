# wheel.sh SEED COUNT: compare
cd /tmp/w/geo; export NODE_PATH=$(npm root -g); [ -z "$KEEP" ] && rm -rf wh/* && timeout 200 node wheel.js $1 $2
for f in wh/*.script; do n=$(basename $f .script); (t=$PWD/wh/$n.d; mkdir -p $t/home $t/run; env -u XDG_DATA_HOME HOME=$t/home XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere XDG_RUNTIME_DIR=$t/run OMG_FONTS=/tmp/w/psl/tools/draw/fonts timeout 60 /tmp/w/memo/desk --size 1100x760 --script $f > wh/$n.out 2>&1) & done; wait
python3 - <<'P'
import glob,re
bad=0
for f in sorted(glob.glob('/tmp/w/geo/wh/*.out')):
    l=[x for x in open(f).read().split('\n') if x and not x.startswith('DISPLAY')]
    sc=open(f.replace('.out','.script')).read()
    steps=re.split(r'\necho \d+ .*\nwindows',sc); k=0; ok=True; last=None
    for i,x in enumerate(l):
        m=re.match(r'(\d+) (.*)$',x)
        if m and i+1<len(l) and int(m[1])==k+1:
            k+=1
            if not l[i+1].startswith(m[2]+':'):
                ok=False; print(f[-8:],k,'chr',m[2],'| our',l[i+1],'|',' '.join(steps[k-1].split('\n')[-9:]).replace('echo','')); break
    if k<14 and ok: ok=False; print(f[-8:],'ended',k,l[-2:])
    bad+=not ok
print(bad,'differ')
P
