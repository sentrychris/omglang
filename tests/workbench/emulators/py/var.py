# var.py TEMPLATE FILTER NAME=v1,v2 ...: builds the core for every combination of the @NAME@ marks and counts passes
import sys,os,itertools,subprocess,re
from concurrent.futures import ThreadPoolExecutor
tpl=open(sys.argv[1]).read(); flt=sys.argv[2]
names=[];vals=[]
for a in sys.argv[3:]:
    n,v=a.split('=',1); names.append(n); vals.append(v.split(','))
def one(combo):
    tag='_'.join(f'{n}{v}' for n,v in zip(names,combo)) or 'base'
    d='/tmp/w/p/'+re.sub('[^A-Za-z0-9_.+-]','.',tag); os.makedirs(d,exist_ok=True)
    s=tpl
    for n,v in zip(names,combo): s=s.replace('@'+n+'@',v)
    s=s.replace('import "','import "/home/user/omglang/tools/gb/') if 'import "/' not in s else s
    open(d+'/core.omg','w').write(s)
    open(d+'/gbt.omg','w').write(open('/tmp/w/gb/gbt.omg').read().replace('/home/user/omglang/tools/gb/core.omg','core.omg'))
    r=subprocess.run(['/home/user/omglang/bin/omg','--emit-c',d+'/gbt.omg',d+'/g.c'],capture_output=True,text=True)
    if r.returncode: return tag,r.stdout+r.stderr
    r=subprocess.run(['clang','-w','-O1','-o',d+'/gbt',d+'/g.c','-lm'],capture_output=True,text=True)
    env=dict(os.environ,GBT_OUT=d)
    r=subprocess.run(['python3','-I','/tmp/w/py/gbt.py',d+'/gbt',flt],capture_output=True,text=True,env=env)
    return tag,(r.stdout+r.stderr[-300:]).strip().split('\n')[-1]
with ThreadPoolExecutor(3) as ex:
    for tag,out in ex.map(one,list(itertools.product(*vals))): print(tag,'|',out,flush=True)
