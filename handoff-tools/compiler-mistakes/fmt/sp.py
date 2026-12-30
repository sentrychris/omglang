# more kinds of changes: a newline or none where one is free, comments inside brackets, remarks, ; , long strings
import random,re,subprocess,sys,os,glob
seed=int(sys.argv[1]); R=random.Random(seed); T='/tmp/fm/bin/omg'
files=glob.glob('/tmp/fm/tests/conformance/*.omg')+glob.glob('/tmp/fm/std/*.omg')+glob.glob('/tmp/fm/examples/*.omg')+glob.glob('/tmp/fm/examples/games/*.omg')+glob.glob('/tmp/fm/tools/lsp/*.omg')+glob.glob('/tmp/fm/src/*.omg')[:0]
files=[f for f in files if '/zz_' not in f]
f=R.choice(files); src=open(f,newline='').read()
tok=re.compile(r'''\"\"\"(?:\\.|[^\\])*?\"\"\"|f?"(?:\\.|[^"\\\n])*"|/\*.*?\*/|\#[^\n]*|\n|[ \t\r]+|\w+|:=|\*\*|//|\?\?|\?\.|\.\.\.|\.\.|<<|>>|<=|>=|==|!=|=>|->|.''',re.S)
ts=tok.findall(src); deep=[]; out=[]; n=0
for i,t in enumerate(ts):
    if t in '([{' and len(t)==1: deep.append(t)
    elif t in ')]}' and len(t)==1 and deep: deep.pop()
    out.append(t)
    inb=deep and deep[-1] in '(['
    r=R.random()
    if t.isspace() and t!='\n' and inb and r<.01: n+=1; out.append('/* r%d */ '%n)
    elif t==',' and inb and r<.05: n+=1; out.append(R.choice(['\n',' # c%d\n'%n,'\n\n\n  # c%d\n'%n,'\n\t']))
    elif t in ('(','[') and r<.03: n+=1; out.append(R.choice(['\n',' # c%d\n'%n,' ','   ']))
    elif t in ('+','and','or','==') and r<.03 : out.append(R.choice(['\n','  ','\n    ']))
    elif t in ('(',')','[',']','{','}',',','+','-','*','/') and r<.1 and not (t=='{' or t=='}'): 
        if t in '])' : pass
        else: out.append(R.choice([' ','  ','']))
s=''.join(out)
if R.random()<.4: s=re.sub(r'(?m)^[ \t]+(?=\S)',lambda m:' '*R.randint(0,9),s) if '"""' not in s else s
d='/tmp/w/fmt/s%d'%seed; os.makedirs(d,exist_ok=True)
base=os.path.dirname(f)+'/zz_fs_%d.omg'%seed
def dis(text):
    open(base,'w',newline='').write(text); r=subprocess.run([T,'--disasm',base],capture_output=True); os.remove(base)
    return r.returncode,r.stdout.decode(errors='replace'),r.stderr.decode(errors='replace')
norm=lambda a: re.sub(r'\b\d+:\d+\b|\bline \d+\b|^\s*\d+ ','',re.sub(r'(__[a-z]+_)\d+',r'\1N',a),flags=re.M)
rc,a,err=dis(s)
p=d+'/x.omg'; open(p,'w',newline='').write(s)
r=subprocess.run([T,'--fmt',p],capture_output=True,text=True); u=open(p,newline='').read()
bad=[]
if rc:
    if u!=s: bad.append('changed a file with an error')
    if r.returncode==0: bad.append('says 0 for a file with an error: '+err[:120].replace('\n',' '))
else:
    if r.returncode: bad.append('fmt exit %d %s'%(r.returncode,r.stderr[:80]))
    rc2,b,e2=dis(u)
    if rc2: bad.append('no longer compiles '+e2[:150].replace('\n',' '))
    elif norm(a)!=norm(b): bad.append('other bytecode')
    c=lambda x: sorted(re.findall(r'#\s*c\d+|/\* r\d+ \*/',x))
    if [re.sub(r'\s','',x) for x in c(s)]!=[re.sub(r'\s','',x) for x in c(u)]: bad.append('comments')
    subprocess.run([T,'--fmt',p],capture_output=True); v=open(p,newline='').read()
    if v!=u: bad.append('second time')
print(seed,'E' if rc else 'ok',f.split('/')[-1],'; '.join(bad)) 
if bad: open(d+'/before.omg','w',newline='').write(s); open(d+'/after.omg','w',newline='').write(u)
else: os.remove(p); os.rmdir(d)
