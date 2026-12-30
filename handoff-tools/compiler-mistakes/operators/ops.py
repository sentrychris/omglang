# Every operator with every pair of kinds of values, in the ways a compiler can see them; the ways to run compared.
# ops.py TOOLCHAIN CHECKED DIR [c]
import sys,subprocess,os,itertools
from concurrent.futures import ThreadPoolExecutor
T,C,D=sys.argv[1:4]; withc=len(sys.argv)>4; os.makedirs(D,exist_ok=True)
V=['"text"','"5"','""','"1.5"','none','true','false','0','1','-1','3','4611686018427387904','-9223372036854775807','1.5','0.0','-0.0','-8.0','(1e308 * 10.0)','[1]','[]','["a"]','{a: 1}','{}','length','P()','to_bytes("ab")']
B=['+','-','*','/','//','%','**','&','|','^','<<','>>','==','!=','<','<=','>','>=','and','or','in','not in','is','is not','??']
A=['+','-','*','/','//','%','**','&','|','^','<<','>>']
H=''';;;omg
class P { alloc x := 1 }
proc id(v) { return v }
alloc n := 0
proc say(v) { n += 1
  alloc t := type_of(v)
  if t == 7 { emit "" + n + " proc" } elif t == 6 { emit "" + n + " " + length(dict_keys(v)) } else { emit f"{n} {t} {v}" } }
proc bad(e) { n += 1
  emit "" + n + " " + e[0:str_find(e, ":")] }
'''
def fits(op,a,b): return not (op in('**','<<','*') and '4611' in a+b or op=='**' and ('922' in a+b or '1e308' in a+b)) or True
def prog(op,form):
    o=[]
    for a,b in itertools.product(V,V):
        if op=='*' and (a[0] in '["' or b[0] in '["') and ('461' in a+b or '1e308' in a+b): continue
        if op in('is','is not') and 'P()' in (a,b): pass
        x,y='(%s)'%a if a[0]=='-' else a,'(%s)'%b if b[0]=='-' else b
        if form=='const': s='say(%s %s %s)'%(x,op,y)
        elif form=='ids': s='say(id(%s) %s id(%s))'%(a,op,b)
        elif form=='half': s='say(id(%s) %s %s)'%(a,op,y)
        elif form=='half2': s='say(%s %s id(%s))'%(x,op,b)
        elif form=='known': s='alloc x := %s\n alloc y := %s\n say(x %s y)'%(a,b,op)
        elif form=='cond': s='if id(%s) %s id(%s) { say(1) } else { say(0) }'%(a,op,b)
        elif form=='aug': s='alloc x := %s\n x %s= %s\n say(x)'%(a,op,b)
        elif form=='auglist': s='alloc x := [0, %s]\n x[1] %s= id(%s)\n say(x[1])'%(a,op,b)
        elif form=='augfield': s='alloc x := {f: %s}\n x.f %s= id(%s)\n say(x.f)'%(a,op,b)
        elif form=='loop': s='alloc x := %s\n for i in 0..1 { x := x %s %s }\n say(x)'%(a,op,y)
        o.append('proc t%d() { try { %s } except e { bad(e) } }\nt%d()'%(len(o),s,len(o)))
    return H+'\n'.join(o)+'\n'
def run(a,**k):
    try: x=subprocess.run(a,capture_output=True,text=True,errors='replace',timeout=100,stdin=subprocess.DEVNULL,**k)
    except subprocess.TimeoutExpired: return 'slow'
    return x.stdout+('' if x.returncode==0 else 'EXIT %d %s'%(x.returncode,x.stderr[-300:]))
def one(j):
    i,(op,form)=j; f='%s/p%d.omg'%(D,i); s=prog(op,form); open(f,'w').write(s); body=s.split('\nproc t')[1:]
    r={'x64':run([C+'/omg',f]),'vm':run([T+'/omg','--vm',f])}
    e=run([T+'/omg','--emit-js',f,f+'.js']); r['js']=run(['node',f+'.js']) if not 'EXIT' in e else e
    if withc:
        e=run([T+'/omg','--emit-c',f,f+'.c'])+run(['gcc','-O0','-w','-fsanitize=undefined','-fno-sanitize=alignment','-o',f+'.x',f+'.c','-lm','-lpthread','-ldl']); r['c']=run([f+'.x']) if not e.count('EXIT') else e
    out=[]; base=r['vm'].split('\n')
    if len(base)<100: return ['%s %s vm: %s'%(op,form,r['vm'][-300:])]
    for w,t in r.items():
        t=t.split('\n')
        if t!=base:
            d=[k for k in range(max(len(t),len(base))) if (t[k] if k<len(t) else None)!=(base[k] if k<len(base) else None)]
            out.append('%s %s %s: %d lines differ'%(op,form,w,len(d))+''.join('\n    %s: vm %s, %s %s'%(body[k].split('\n')[0][:90].split('{',2)[-1] if k<len(body) else '',base[k] if k<len(base) else None,w,t[k] if k<len(t) else t[-1]) for k in d[:4]))
    return out
jobs=[(op,f) for op in B for f in ('const','ids','half','half2','known','cond','loop')]+[(op,f) for op in A for f in ('aug','auglist','augfield')]
with ThreadPoolExecutor(4) as p:
    for r in p.map(one,enumerate(jobs)):
        for l in r: print(l,flush=True)
print(len(jobs),'programs of',len(V)**2,'expressions')
