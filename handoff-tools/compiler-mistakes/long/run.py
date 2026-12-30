"""run.py FROM TO WAYS [STEPS] [JOBS]: programs of gen.py every way (vm x64 mem js c arm); says what differs, and
how much memory each way took at most when that is much"""
import sys,subprocess,os,re
from concurrent.futures import ThreadPoolExecutor
a,b=int(sys.argv[1]),int(sys.argv[2]); ways=sys.argv[3].split(','); steps=sys.argv[4] if len(sys.argv)>4 else '60000'
jobs=int(sys.argv[5]) if len(sys.argv)>5 else 3
T=os.path.realpath(os.environ.get('TC','/tmp/tc4'))+'/omg'; K=os.path.realpath(os.environ.get('CK','/tmp/checked4'))+'/omg'
D='/tmp/w/long/r'; os.makedirs(D,exist_ok=True); H='/tmp/w/long/'
def sh(cmd,t=300):
    r=subprocess.run(['python3',H+'mem.py',str(t)]+cmd,capture_output=True,errors='replace',stdin=subprocess.DEVNULL)
    e=r.stderr.strip().split('\n'); return r.stdout+'\n'.join(l for l in e[:-1] if not l.startswith('  '))[:300], e[-1]
def one(s):
    f='%s/s%d.omg'%(D,s); open(f,'w').write(subprocess.run(['python3',H+'gen.py',str(s)],capture_output=True,text=True).stdout)
    res={}
    for w in ways:
        p='%s/s%d.%s'%(D,s,w)
        if w=='vm': c=[T,'--vm',f,steps]
        elif w=='x64': c=[T,f,steps]
        elif w=='mem': c=[K,f,steps]
        elif w=='js': subprocess.run([T,'--emit-js',f,p+'.js'],capture_output=True); c=['node',p+'.js',steps]
        elif w=='c': subprocess.run([T,'--emit-c',f,p+'.c'],capture_output=True); subprocess.run(['cc','-O1','-w','-o',p,p+'.c','-lm','-ldl']); c=[p,steps]
        elif w=='san': subprocess.run([T,'--emit-c',f,p+'.c'],capture_output=True); subprocess.run(['cc','-O1','-w','-fsanitize=address,undefined','-fno-sanitize-recover=undefined','-o',p,p+'.c','-lm','-ldl']); c=[p,steps]
        elif w=='arm': subprocess.run([T,'--build',f,p,'--target','linux-arm64'],capture_output=True); c=['qemu-aarch64','-L','/usr/aarch64-linux-gnu',p,steps]
        res[w]=sh(c)
    ref=res[ways[0]]; msg=[]
    for w in ways:
        o,i=res[w]
        if o!=ref[0]: 
            x=ref[0].split('\n'); y=o.split('\n'); k=next((k for k in range(min(len(x),len(y))) if x[k]!=y[k]),min(len(x),len(y)))
            msg.append('DIFFERENT seed %d %s line %d: %s | %s'%(s,w,k,x[k:k+1],y[k:k+1]))
        m=re.search(r'exit (\S+) (\S+) (\d+) MB',i)
        if m.group(1)!='0': msg.append('seed %d %s: %s'%(s,w,i))
        if int(m.group(3))>(200 if w in('js','arm') else 400 if w=='san' else 60): msg.append('seed %d %s: memory %s'%(s,w,i))
    if not msg:
        for w in ways:
            for e in ('','.js','.c'):
                try: os.remove('%s/s%d.%s%s'%(D,s,w,e))
                except OSError: pass
    return msg, res
n=0
with ThreadPoolExecutor(jobs) as ex:
    for msg,res in ex.map(one,range(a,b)):
        n+=1
        for m in msg: print(m,flush=True)
print(n,'programs',ways,'steps',steps)
