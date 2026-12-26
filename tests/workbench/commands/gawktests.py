import subprocess, os, sys, tempfile, shutil, glob
from concurrent.futures import ThreadPoolExecutor
T=glob.glob('/tmp/gawksrc/x/*/test')[0]
env={'PATH':os.environ['PATH'],'HOME':'/root','LC_ALL':'C.UTF-8','TZ':'UTC','AWKPATH':'.'}
import queue
Q=queue.Queue()
for i in range(4):
    d='/tmp/gt%d'%i
    if not os.path.exists(d): shutil.copytree(T,d,symlinks=True)
    Q.put(d)
def run(exe,name):
    d=Q.get()
    try:
        inp=d+'/'+name+'.in'
        si=open(inp,'rb') if os.path.exists(inp) else subprocess.DEVNULL
        try: r=subprocess.run([exe,'-f',name+'.awk']+([name+'.in'] if name.startswith('argcas') else []),cwd=d,env=env,capture_output=True,timeout=6,stdin=si)
        except subprocess.TimeoutExpired: return ('timeout',b'',b'')
        return r.returncode,r.stdout,r.stderr
    finally: Q.put(d)
names=sorted(os.path.basename(f)[:-4] for f in glob.glob(T+'/*.awk'))
only=sys.argv[1:]
def one(n):
    t=time.time(); g=run('/usr/bin/gawk',n); t1=time.time(); o=run('/tmp/ub/awk',n); t2=time.time()
    if t2-t1>1.0: slow.append((n,round(t1-t,1),round(t2-t1,1)))
    return n,g,o
import time
slow=[]
bad=[]
with ThreadPoolExecutor(4) as ex:
    for n,g,o in ex.map(one, only or names):
        same = g[0]==o[0] and g[1]==o[1]
        if not same or only:
            bad.append(n); print('---',n)
            if g[1]!=o[1]:
                a=g[1].split(b'\n'); b=o[1].split(b'\n')
                k=next((i for i in range(min(len(a),len(b))) if a[i]!=b[i]), min(len(a),len(b)))
                print('  line',k+1,'of',len(a),len(b)); print('  G',a[k:k+2]); print('  O',b[k:k+2])
            print('  exit',g[0],o[0],'\n  Ge',g[2][:200],'\n  Oe',o[2][:200])
print(len(only or names),'programs',len(bad),'differ')
print('slow',slow)
