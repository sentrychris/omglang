# random layouts: spaces, tabs, comments and newlines where they change nothing, CRLF, no newline at the end
import random,re,subprocess,sys,os,glob
seed=int(sys.argv[1]); R=random.Random(seed); T='/tmp/fm/bin/omg'
files=glob.glob('/tmp/fm/tests/conformance/*.omg')+glob.glob('/tmp/fm/std/*.omg')+glob.glob('/tmp/fm/examples/*.omg')+glob.glob('/tmp/fm/examples/games/*.omg')
f=R.choice(files); src=open(f,newline='').read()
tok=re.compile(r'''f?"(?:\\.|[^"\\])*"|\#[^\n]*|\n|[ \t]+|\w+|[^\w\s"#]+''',re.S)
out=[]; n=0; line_has=False
if 'f"' in src and re.search(r'f"[^"\n]*\{[^}"\n]*"',src): pass
cur=[]
for line in src.split('\n'):
    l=line
    if '"' not in l and '#' not in l and l.strip() and l.strip()!=';;;omg':
        parts=re.findall(r'[ \t]+|[^ \t]+',l)
        parts=[(' '*R.randint(1,4) if R.random()<.7 else '\t') if p.isspace() and R.random()<.3 else p for p in parts]
        l=''.join(parts)
        r=R.random()
        if r<.08: n+=1; l+=R.choice([' ','','   ','\t'])+'# c%d'%n
        elif r<.12: l+=' '*R.randint(1,5)
        elif r<.16: l+='\n'*R.randint(1,3)
        elif r<.2: n+=1; l=R.choice(['','      ','\t'])+'#%sc%d\n'%(R.choice(['',' ','#','  ']),n)+l
        elif r<.24 and re.search(r'[(\[{,]$',l.rstrip()): l+='\n\n'
    cur.append(l)
t='\n'.join(cur)
e=R.random()
if e<.15: t=t.replace('\n','\r\n')
elif e<.3: t=t.rstrip('\n')
elif e<.4: t=t+'\n\n\n'
elif e<.45: t=t+'# last'
d='/tmp/w/fmt/%d'%seed; os.makedirs(d,exist_ok=True)
base=os.path.dirname(f)+'/zz_fmt_%d.omg'%seed
def disasm(text):
    open(base,'w',newline='').write(text)
    r=subprocess.run([T,'--disasm',base],capture_output=True)
    a=r.stdout.decode(errors='replace'); os.remove(base)
    a=re.sub(r'(?m)^.*(?:line|LINE).*$','',a) if False else a
    return r.returncode,a,r.stderr.decode(errors='replace')
def norm(a): return re.sub(r'\b\d+:\d+\b|\bline \d+\b|^\s*\d+ ','',re.sub(r'(__[a-z]+_)\d+',r'\1N',a),flags=re.M)
def comments(text): return sorted(re.findall(r'#[^"\n]*c\d+',text))
rc,a,err=disasm(t)
if rc: print(seed,f,'does not compile after the change',err[:100].replace('\n',' ')); os.rmdir(d); sys.exit()
p=d+'/x.omg'; open(p,'w',newline='').write(t)
r=subprocess.run([T,'--fmt',p],capture_output=True,text=True)
u=open(p,newline='').read()
rc2,b,err2=disasm(u)
bad=[]
if r.returncode: bad.append('fmt exit %d %s'%(r.returncode,r.stderr[:80]))
if rc2: bad.append('no longer compiles: '+err2[:150].replace('\n',' '))
elif norm(a)!=norm(b):
    import difflib
    bad.append('other bytecode '+' | '.join(list(difflib.unified_diff(norm(a).split('\n'),norm(b).split('\n'),lineterm='',n=0))[2:8])[:300])
c1=[re.sub(r'^#+\s*','',c) for c in comments(t)]; c2=[re.sub(r'^#+\s*','',c) for c in comments(u)]
if sorted(c1)!=sorted(c2): bad.append('comments %d %d'%(len(c1),len(c2)))
subprocess.run([T,'--fmt',p],capture_output=True); v=open(p,newline='').read()
if v!=u: bad.append('not the same the second time')
if bad: print(seed,f,'; '.join(bad)); open(d+'/before.omg','w',newline='').write(t); open(d+'/after.omg','w',newline='').write(u)
else:
    os.remove(p); os.rmdir(d)
