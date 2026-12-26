# files.py ALL WORKTREE: instructions per kernel file, from diff.py's list
import re,sys,glob,collections
w={}
for f in glob.glob(sys.argv[2]+'/tools/os/kernel/*.omg'):
    for m in re.finditer(r'^proc (\w+)',open(f).read(),re.M): w[m.group(1)]=f.split('/')[-1][:-4]
c=collections.Counter(); t=collections.defaultdict(list)
for l in open(sys.argv[1]):
    m=re.match(r'\s*([\d.]+)\s+([\d.]+) calls\s+(\S+)',l)
    if m:
        f=w.get(m.group(3),'?'); c[f]+=float(m.group(1)); t[f].append((float(m.group(1)),float(m.group(2)),m.group(3)))
for f,v in c.most_common(int(sys.argv[3]) if len(sys.argv)>3 else 30): print('%8.0f %-12s %s'%(v,f,', '.join('%s %.0f/%.1f'%(n,a,b) for a,b,n in t[f][:7])))
