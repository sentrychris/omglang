# Calls of procs and classes that the compiler knows: does it refuse the wrong ones, and those only, and with which words?
import os,sys,random,subprocess,re
os.environ['GOOD']=''; T=sys.argv[2]
src=open('/tmp/w/kt/named.py').read().split('TR=[]; exp=[]')[0]
sys.argv=['x',sys.argv[1],'/tmp/w/nmd/st%s'%sys.argv[1]]; os.makedirs(sys.argv[2],exist_ok=True)
WANT=True
exec(src.replace('good=ALLGOOD or r()<(1 if p.known else .85)','good=WANT'))
TR=[]
known=[p for p in PROCS if p.known==1 and not p.ref.startswith('super')]+[p for p in CLS if p.known==1]
n0=len('\n'.join(out).split('\n')); lines={}
for i in range(120):
    WANT=r()<.5; p=pick(known); 
    c=call(p,2)
    if not c: continue
    out.append('proc u%d() { return %s }'%(i,c.t)); lines[n0+1+len(lines)]=(WANT,c.t)
f=sys.argv[2]+'/p.omg'; open(f,'w').write('\n'.join(out)+'\n')
k=subprocess.run([T+'/omg','--check',f],capture_output=True,text=True); said=set(int(x) for x in re.findall(r'^File "[^"]*p\.omg", line (\d+)',k.stderr+k.stdout,re.M))
for l,(w,t) in lines.items():
    if w==(l in said): print(sys.argv[1],'line',l,'good' if w else 'bad','but','said' if l in said else 'not said',t[:200])
print(sys.argv[1],len(lines),sum(not w for w,_ in lines.values()),len(said)) if len(sys.argv)<0 else None
open('/tmp/w/nmd/count','a').write('static %d\n'%len(lines))
