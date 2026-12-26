#!/bin/bash
# shotdiff.sh A B: pictures that differ between two sweeps
python3 -I - $1 $2 <<'P'
import glob,os,sys
d=[]
for f in sorted(glob.glob('/tmp/w/%s/*.ppm'%sys.argv[1])):
    g=f.replace('/%s/'%sys.argv[1],'/%s/'%sys.argv[2]); a=open(f,'rb').read(); b=open(g,'rb').read()
    if a!=b: d.append((sum(a[i:i+3]!=b[i:i+3] for i in range(15,len(a),3)),os.path.basename(f)))
d.sort(reverse=True); print(len(d),'differ',d[:20])
P
