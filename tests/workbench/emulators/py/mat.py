# mat.py REGEX BIN...: what each build reads in the gambatte tests that match
import sys,re,glob,subprocess
src=open('/tmp/w/refs/gamb/test/testrunner.cpp').read()
rows=[l for l in src[src.index('#define O 0x000000'):src.index('#undef O')].split('\n') if re.match(r'^\t\t[_O],',l)]
FONT=[[sum((c=='O')<<(7-i) for i,c in enumerate(re.findall('[_O]',rows[d*8+y])[:8])) for y in range(8)] for d in range(16)]
fs=[p for p in sorted(glob.glob('/tmp/roms/gbbundle/gambatte/**/*.gb*',recursive=True)) if re.search(sys.argv[1],p) and 'cgb04c' in p]
open('/tmp/w/mat.lst','w').write(''.join(f'{p};16;2;tiles;\n' for p in fs))
col=[]
for b in sys.argv[2:]:
    o=subprocess.run([b,'/tmp/w/mat.lst'],capture_output=True,text=True).stdout.splitlines(); r=[]
    for l in o:
        v=[int(x) for x in l.split(';')[5].split(',')]; r.append(''.join('%X'%FONT.index(v[t*8:t*8+8]) if v[t*8:t*8+8] in FONT else '.' for t in range(2)))
    col.append(r)
for i,p in enumerate(fs):
    n=re.sub(r'\.gbc?$','',p.split('/')[-1]); w=re.search('out([0-9A-F]+)',n).group(1)
    print('%-44s want %-3s'%(n.split('_cgb04c')[0],w),' '.join((c[i][:len(w)]+('*' if c[i][:len(w)]==w else ' ')) for c in col))
