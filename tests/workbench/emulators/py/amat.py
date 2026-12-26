import sys,subprocess,glob,re
rx=sys.argv[1]; bins=sys.argv[2:]
fs=[p for p in sorted(glob.glob('/tmp/roms/gbbundle/gambatte/**/*.gb*',recursive=True)) if re.search(rx,p) and 'outaudio' in p]
import os
def run(b,dm):
    l='/tmp/w/amat%d_%s.lst'%(dm,b.replace('/','_')); open(l,'w').write(''.join(f'{p};16;{dm};tiles;\n' for p in fs))
    o=subprocess.run([b,l],capture_output=True,text=True).stdout.splitlines()
    return [int(x.split(';')[5].split(',')[-1]) for x in o]
for dm,hw in ((1,'dmg08'),(2,'cgb04c')):
    cols=[run(b,dm) for b in bins]
    for i,p in enumerate(fs):
        n=os.path.basename(p); m=re.search(hw+r'\w*?_?out(audio[01])',n)
        if not m: continue
        print(hw,'%-52s'%n[:52],m.group(1)[-1],' ',' '.join(('1' if c[i]>8 else '0') for c in cols),' ',cols[0][i])
