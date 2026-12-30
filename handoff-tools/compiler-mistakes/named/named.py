# Programs that call with names, and what they have to print (ADR 86). named.py SEED > p.omg ; expected goes to argv[2]
import random,sys
import os
ALLGOOD=os.environ.get("GOOD")
R=random.Random(int(sys.argv[1])); r=R.random; pick=R.choice
class Err(Exception): pass
NAMES=['a','b','c','width','height','block','value','name','key','index','call','list','self_','f','text','args_','n','x','y','count','kind','of','to','at','by','on_','id','default','type_','proc_']
NAMES+=['p%d'%i for i in range(60)]
def show(v,inside=False):
    if isinstance(v,list): return '['+', '.join(show(x,True) for x in v)+']'
    if isinstance(v,bool): return 'true' if v else 'false'
    if v is None: return 'none' if inside else ''
    if isinstance(v,str): return '"%s"'%v if inside else v
    return str(v)
def lit(v):
    if v is None: return 'none'
    return show(v,True) if not isinstance(v,int) or isinstance(v,bool) or v>=0 else '(%d)'%v
uid=[0]
def fresh(p): uid[0]+=1; return p+str(uid[0])
def value():
    k=r()
    if k<.5: return R.randrange(-5,100)
    if k<.75: return pick(['s','tt','','x y'])+str(R.randrange(9))
    if k<.9: return [R.randrange(9) for _ in range(R.randrange(3))]
    return pick([True,False,None])
class E:  # an expression: text and what it does in the model, with trace
    def __init__(s,t,f): s.t=t; s.f=f
def expr(env=(),depth=0,bad=.02):
    v=value(); k=r(); n=R.randrange(1000)
    if k<bad:
        def f(tr,e): tr.append(n); raise Err('ValueError')
        return E('bad(%d)'%n,f)
    if env and k<.4:
        p=pick(list(env)); return E(p,lambda tr,e:e[p])
    if env and k<.5:
        p=pick(list(env))
        def f(tr,e): tr.append(n); return [e[p],v]
        return E('tr([%s, %s], %d)'%(p,lit(v),n),f)
    if k<.8:
        def f(tr,e): tr.append(n); return v
        return E('tr(%s, %d)'%(lit(v),n),f)
    return E(lit(v),lambda tr,e:v)
class P:  # a proc: params [(name, default E or None)]
    def __init__(s,ref,params,known,prefix='',own=None,tail=''): s.ref=ref; s.params=params; s.known=known; s.own=own; s.tail=tail
def params(n,used=()):
    names=R.sample([x for x in NAMES if x not in used],n); 
    if r()<.15 and n: names[R.randrange(n)]='_'+names[0]+'_h'
    least=R.randrange(n+1) if r()<.8 else n; out=[]
    for i,x in enumerate(names):
        out.append((x,expr(names[:i],bad=.03) if i>=least else None))
    return out
def head(ps): return ', '.join(x+(' := '+d.t if d else '') for x,d in ps)
def body(ps,tag,extra=''): return 'return [%s]'%', '.join(['"%s"'%tag]+[x for x,_ in ps]+([extra] if extra else []))
def bind(ps,pos,named):  # the values of the parameters: E or DEFAULT; Err when it does not fit
    if len(pos)>len(ps): return None
    got={ps[i][0]:i for i in range(len(pos))}
    for n in named:
        if n in got or n.startswith('_') or n not in [x for x,_ in ps]: return None
        got[n]=1
    for x,d in ps:
        if x not in got and d is None: return None
    return True
def call(p,depth=0,env=()):
    ps=p.params; n=len(ps); good=ALLGOOD or r()<(1 if p.known else .85)
    for _ in range(50):
        k=R.randrange(n+1) if r()<.7 else 0
        rest=[x for x,d in ps[k:] if not x.startswith('_')]
        need=[x for x,d in ps[k:] if d is None]
        if good:
            if any(x.startswith('_') for x in need): continue
            opt=[x for x in rest if x not in need]; named=need+R.sample(opt,R.randrange(len(opt)+1)); 
        else:
            named=R.sample(rest,R.randrange(len(rest)+1))+([pick(NAMES)] if r()<.6 else [])
            named=list(dict.fromkeys(named))
            if r()<.2: k+=R.randrange(3)
        R.shuffle(named); pos=['']*k
        if bool(bind(ps,pos,named))==good and (named or r()<.2): break
    else: return None
    def arg():
        if depth<2 and r()<.12:
            c=call(pick(PROCS),depth+1,env)
            if c: return c
        return expr(env)
    A=[arg() for _ in pos]; N=[(x,arg()) for x in named]
    t='%s(%s%s)'%(p.ref,', '.join([a.t for a in A]+['%s: %s'%(x,a.t) for x,a in N]),'')
    piped=False
    if A and depth==0 and r()<.1 and not p.known==2:
        t='%s |> %s(%s)'%(A[0].t if A[0].t[0]!='(' else A[0].t,p.ref,', '.join([a.t for a in A[1:]]+['%s: %s'%(x,a.t) for x,a in N])); piped=True
    def f(tr,e):
        vals=[a.f(tr,e) for a in A]; nv=[(x,a.f(tr,e)) for x,a in N]
        if not good: raise Err('TypeError')
        E2=dict(zip([x for x,_ in ps],vals)); E2.update(nv)
        for x,d in ps:
            if x not in E2: E2[x]=d.f(tr,E2)
        return p.own(E2) 
    return E(t,f)
PROCS=[]; out=[';;;omg','alloc trace := []','proc tr(v, n) { append(trace, n)\n    return v }','proc bad(n) { append(trace, n)\n    raise("ValueError", "bad") }']
mod=[';;;omg','alloc trace := []','proc tr(v, n) { append(trace, n)\n    return v }','proc bad(n) { append(trace, n)\n    raise("ValueError", "bad") }']
def row(tag,ps,ex=None): return lambda e:[tag]+[e[x] for x,_ in ps]+(ex(e) if ex else [])
def add(ref,ps,known,own): PROCS.append(P(ref,ps,known,own=own))
def size(): return pick([1,2,2,3,3,4,5,6]) if r()<.96 else pick([20,31,32,33,40])
for i in range(3+R.randrange(4)):   # procs at the top level
    n=fresh('go'); ps=params(size()); 
    if r()<.25 and PROCS and [q for q in PROCS if q.known==1]:   # a tail call with names in its body
        q=pick([q for q in PROCS if q.known==1]); c=None
        plain=[x for x,_ in ps]
        c=call(q,2,plain)
        if c:
            out.append('proc %s(%s) { return %s }'%(n,head(ps),c.t)); add(n,ps,1,(lambda c:lambda e:c.f(TR,e))(c)); continue
    out.append('proc %s(%s) { %s }'%(n,head(ps),body(ps,n))); add(n,ps,1,row(n,ps))
    if r()<.7:
        v=fresh('held'); out.append('alloc %s := %s'%(v,n)); out.append('if length(args) > 90 { %s := none }'%v); add(v,ps,0,row(n,ps))
    if r()<.3: add('[%s][0]'%n,ps,0,row(n,ps))
    if r()<.3: v=fresh('box'); out.append('alloc %s := {go: %s}'%(v,n)); add(v+'.go',ps,0,row(n,ps)); add(v+'["go"]',ps,0,row(n,ps))
for i in range(R.randrange(3)):     # closures
    m=fresh('make'); ps=params(size(),('k','seen')); k=R.randrange(50); v=fresh('made')
    out.append('proc %s(k) { alloc seen := 0\n    return proc(%s) { seen += 1\n        %s } }\nalloc %s := %s(%d)'%(m,head(ps),body(ps,m,'k'),v,m,k)); add(v,ps,0,row(m,ps,(lambda k:lambda e:[k])(k)))
for i in range(1+R.randrange(3)):   # classes
    c=fresh('C'); ip=params(size(),('self','got')); base=None
    ms=[]; txt=['class %s {'%c,'    alloc got := 0','    proc init(%s) { self.got := [%s] }'%(head(ip),', '.join(x for x,_ in ip))]
    meth=[]
    for _ in range(1+R.randrange(3)):
        m=pick(['draw','move','set','get','block','up']); 
        if m in [q[0] for q in meth]: continue
        ps=params(size(),('self',)); meth.append((m,ps)); txt.append('    proc %s(%s) { %s }'%(m,head(ps),body(ps,c+m,'self.tag()')))
    sm=fresh('st'); sp=params(size(),('self',)); txt.append('    static proc %s(%s) { %s }'%(sm,head(sp),body(sp,sm)))
    txt.append('    proc tag() { return "%s" }'%c); txt.append('}'); out.append('\n'.join(txt))
    o=fresh('obj'); ia=[value() for _ in ip]; out.append('alloc %s := %s(%s)'%(o,c,', '.join(lit(v) for v in ia)))
    for m,ps in meth: add('%s.%s'%(o,m),ps,0,row(c+m,ps,(lambda c:lambda e:[c])(c)))
    add('%s.%s'%(c,sm),sp,0,row(sm,sp))
    w=fresh('new'); out.append('proc %s(o) { return o.got }'%w)
    P0=P(c,ip,1,own=(lambda ip:lambda e:[e[x] for x,_ in ip])(ip)); P0.got=w; NEW=P0
    globals().setdefault('CLS',[]).append(P0)
    cv=fresh('cls'); out.append('alloc %s := %s\nif length(args) > 90 { %s := none }'%(cv,c,cv)); P1=P(cv,ip,0,own=P0.own); P1.got=w; CLS.append(P1)
    if r()<.7:  # one that extends it, with other names, and super
        d=fresh('D'); m,ps=pick(meth); qs=params(size(),('self',)); sc=None
        for _ in range(20):
            q=P('super.'+m,ps,1,own=row(c+m,ps,(lambda d:lambda e:[d])(d))); sc=call(q,2,[x for x,_ in qs])
            if sc: break
        if sc:
            out.append('class %s extends %s {\n    proc tag() { return "%s" }\n    proc %s(%s) { return ["over", %s] }\n    proc me(%s) { return self.%s }\n}'%(d,c,d,m,head(qs),sc.t,'',(lambda z:z)(m)+'('+', '.join(lit(1) for x,dd in qs if dd is None)+')'))
            o2=fresh('obj'); out.append('alloc %s := %s(%s)'%(o2,d,', '.join(lit(v) for v in ia)))
            add('%s.%s'%(o2,m),qs,0,(lambda sc:lambda e:['over',sc.f(TR,e)])(sc))
            for m2,p2 in meth:
                if m2!=m: add('%s.%s'%(o2,m2),p2,0,row(c+m2,p2,(lambda d:lambda e:[d])(d)))
if r()<.5:   # from another file
    for i in range(1+R.randrange(2)):
        n=fresh('far'); ps=params(size()); mod.append('proc %s(%s) { %s }'%(n,head(ps),body(ps,n))); add('m.'+n,ps,1,row(n,ps))
    out.insert(1,'import "named_m.omg" as m')
    out[2]='alloc trace := m.trace'
open(sys.argv[2]+'/named_m.omg','w').write('\n'.join(mod)+'\n')
TR=[]; exp=[]
def stmt(i):
    if r()<.15 and CLS:
        p=pick(CLS); c=call(p)
        if not c: return
        t='%s(%s)'%(p.got,c.t)
        if '|>' in c.t: return
    else:
        c=call(pick(PROCS)); 
        if not c: return
        t=c.t
    form=pick(['emit','emit','proc','loop','comp','var','defer','cond','tail','item'])
    del TR[:]
    def go(env={}):
        try: return c.f(TR,{}),None
        except Err as e: return None,str(e)
        except RecursionError: raise
    times=1
    if form=='emit': s='emit %s'%t
    elif form=='proc': s='proc t%d() { alloc z := %s\n    emit z }\nt%d()'%(i,t,i)
    elif form=='tail': s='proc t%d() { return %s }\nemit t%d()'%(i,t,i)
    elif form=='loop': s='for i in 0..2 { emit %s }'%t; times=2
    elif form=='comp': s='for z in [%s for i in [1, 2]] { emit z }'%t; times=3
    elif form=='var': s='alloc v%d := %s\nemit v%d'%(i,t,i)
    elif form=='item': s='emit {a: %s}.a'%t
    elif form=='defer': s='proc t%d() { defer { emit %s }\n    return 0 }\nt%d()'%(i,t,i)
    elif form=='cond': s='if %s != 77 { emit "yes" }'%('('+t+')')
    lines=[]; ok=True
    if times==3:
        vs=[]
        for _ in range(2):
            v,e=go()
            if e: break
            vs.append(v)
        if e: lines.append(e)
        else: lines+= [show(v) for v in vs]
    else:
        for _ in range(times):
            v,e=go()
            if e: lines.append(e); break
            lines.append('yes' if form=='cond' else show(v))
    out.append('try {\n%s\n} except e { emit e[0:str_find(e, ":")] }\nemit trace\nlist_truncate(trace, 0)'%s if 'proc t' not in s and 'alloc v' not in s else ('%s'%(s[:s.rindex('\n')])+'\ntry { %s } except e { emit e[0:str_find(e, ":")] }\nemit trace\nlist_truncate(trace, 0)'%s[s.rindex('\n')+1:] if 'proc t' in s else 'try {\n%s\n} except e { emit e[0:str_find(e, ":")] }\nemit trace\nlist_truncate(trace, 0)'%s))
    exp.extend(lines); exp.append(show(list(TR)))
for i in range(int(sys.argv[3]) if len(sys.argv)>3 else 40): stmt(i)
out.append('emit "end"'); exp.append('end')
open(sys.argv[2]+'/p.omg','w').write('\n'.join(out)+'\n'); open(sys.argv[2]+'/exp','w').write('\n'.join(exp)+'\n')
