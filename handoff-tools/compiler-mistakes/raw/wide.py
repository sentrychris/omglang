#!/usr/bin/env python3
# wide.py SEED PROCS: a raw-mode program over all 64 bits on stdout, what it has to print on stderr.
# Expressions are evaluated here as docs/12-raw-mode.md says.
import random,sys,struct
R=random.Random(int(sys.argv[1])); PROCS=int(sys.argv[2])
M=(1<<64)-1
def s64(v): v&=M; return v-(1<<64) if v>>63 else v
SPEC=[0,1,2,3,-1,-2,7,8,9,10,12,15,16,24,31,32,63,64,100,127,128,255,256,1000,4095,4096,65535,65536,1000000,2**31-1,2**31,2**31+1,-2**31,-2**31-1,2**32-1,2**32,2**32+1,2**47,2**53,2**62,2**63-1,-2**63,-2**63+1,-100,-7,-128,-129,0x5555555555555555,-0x123456789abcdef]
def num():
    k=R.random()
    if k<.6: return R.choice(SPEC)
    if k<.8: return s64(R.getrandbits(64))
    return R.randrange(-300,300)
def lit(v):
    if v==-2**63: return '(-9223372036854775807 - 1)'
    return str(v) if v>=0 else f'({v})' if R.random()<.5 else f'-{-v}' if False else f'({v})'
BUF=512
class P: pass
procs=[]
class G:
    def __init__(s,np): s.vars=[f'a{i}' for i in range(np)]; s.fixed=set(); s.n=0; s.calls=3; s.circle=None
    def e(s,d=0):
        k=R.random()
        if s.circle and s.calls>0 and R.random()<.12:
            s.calls-=1; i=R.choice(s.circle); return ('call',i,[('b','-',('v','a0'),('n',1))]+[s.e(d+2) for _ in range(procs[i].np-1)],False)
        if d>4 or k<.22: return ('v',R.choice(s.vars)) if s.vars and R.random()<.7 else ('n',num())
        if k<.24: return ('g',R.randrange(4))
        if k<.50: return ('b',R.choice(['+','-','*','&','|','^','+','-']),s.e(d+1),s.e(d+1))
        if k<.58:
            n=('n',R.randrange(64)) if R.random()<.6 else ('b','&',s.e(d+1),('n',63))
            return ('b',R.choice(['<<','>>','lsr']),s.e(d+1),n)
        if k<.68:
            op=R.choice(['//','%','udiv','umod'])
            r=R.random()
            if r<.6:
                c=num()
                while c in(0,-1): c=num()
                return ('b',op,s.e(d+1),('n',c))
            return ('b',op,s.e(d+1),('b','|',('b','&',s.e(d+1),('n',R.choice([255,65535,2**31-1,2**40-1,2**62-1]))),('n',1)))
        if k<.76: return ('c',R.choice(['<','<=','>','>=','==','!=','ult']),s.e(d+1),s.e(d+1))
        if k<.80: return ('t',s.cond(d+1),s.e(d+1),s.e(d+1))
        if k<.83: return ('u',R.choice(['-','~','not']),s.e(d+1))
        if k<.86: return ('b','mulhi',s.e(d+1),s.e(d+1))
        if k<.94: return ('p',R.choice([8,16,32,64]),s.at(d+1))
        if k<.96 and s.vars: return ('b',R.choice(['&','%']),('v',R.choice(s.vars)),('n',R.choice([1,3,7,8,15,255,4095,65535,2**32-1])))
        if procs and s.calls>0:
            s.calls-=1; i=R.randrange(len(procs)); return ('call',i,[s.e(d+2) for _ in range(procs[i].np)],R.random()<.25)
        return ('n',num())
    def at(s,d):
        c=R.randrange(0,BUF-256) if R.random()<.5 else 8*R.randrange(0,(BUF-256)//8)
        r=R.random()
        if r<.3: return ('at',c,None,1)
        return ('at',c,('b','&',s.e(d+1),('n',R.choice([7,15,31]))),R.choice([1,2,4,8]))
    def cond(s,d):
        k=R.random()
        if k<.6: return ('c',R.choice(['<','<=','>','>=','==','!=','ult']),s.e(d+1),s.e(d+1))
        if k<.8: return ('l',R.choice(['and','or']),s.cond(d+1),s.cond(d+1))
        if k<.9: return ('u','not',s.cond(d+1))
        return s.e(d+1)
    def st(s,loops):
        k=R.random(); free=[v for v in s.vars if v not in s.fixed]
        if k<.2 and s.n<12:
            v=f'v{s.n}'; s.n+=1; x=s.e(); s.vars.append(v); return ('alloc',v,x)
        if k<.42 and free: return ('set',R.choice(free),s.e())
        if k<.50: return ('gset',R.randrange(4),s.e())
        if k<.66: return ('poke',R.choice([8,16,32,64]),s.at(0),s.e())
        if k<.72 and free: return ('atom',R.choice(['xadd','xchg','cmpxchg']),R.choice(free),8*R.randrange(20),s.e(2),s.e(2))
        if k<.76: return ('mem',R.choice(['cpy','set','cpy64','set32']),8*R.randrange(20),8*R.randrange(20)+200,R.randrange(0,40),s.e(2))
        if k<.90: return ('if',s.cond(0),s.block(loops,1+R.randrange(3)),s.block(loops,1+R.randrange(2)) if R.random()<.5 else [])
        if k<.96 and loops<2:
            v=f'i{s.n}'; s.n+=1; s.vars.append(v); s.fixed.add(v)
            b=s.block(loops+1,1+R.randrange(4)); r=('loop',v,1+R.randrange(6),b); s.fixed.discard(v); return r
        return ('ret',s.e())
    def block(s,loops,n):
        h=len(s.vars); o=[s.st(loops) for _ in range(n)]; del s.vars[h:]; return o
def tx(e):
    k=e[0]
    if k=='v': return e[1]
    if k=='n': return lit(e[1])
    if k=='g': return f'g{e[1]}'
    if k=='b':
        a,b=tx(e[2]),tx(e[3])
        return f'__{e[1]}({a}, {b})' if e[1][0].isalpha() else f'({a} {e[1]} {b})'
    if k=='c': return f'__ult({tx(e[2])}, {tx(e[3])})' if e[1]=='ult' else f'({tx(e[2])} {e[1]} {tx(e[3])})'
    if k=='l': return f'({tx(e[2])} {e[1]} {tx(e[3])})'
    if k=='t': return f'({tx(e[1])} ? {tx(e[2])} : {tx(e[3])})'
    if k=='u': return f'({e[1]} {tx(e[2])})' if e[1]=='not' else f'({e[1]}({tx(e[2])}))'
    if k=='p': return f'__peek{e[1]}({ta(e[2])})'
    if k=='call':
        a=[tx(x) for x in e[2]]
        return f'__icall{len(a)}('+', '.join([f'p{e[1]}']+a)+')' if e[3] and len(a)<=6 else f'p{e[1]}('+', '.join(a)+')'
def ta(a):
    if a[2] is None: return f'buf + {a[1]}'
    i=tx(a[2]); return f'buf + {a[1]} + {i}'+(f' * {a[3]}' if a[3]>1 else '') if R.random()<.7 else f'buf + {i} * {a[3]} + {a[1]}'
def ts(s,ind):
    k=s[0]
    if k=='alloc': return f'{ind}alloc {s[1]} := {tx(s[2])}\n'
    if k=='set': return f'{ind}{s[1]} := {tx(s[2])}\n'
    if k=='gset': return f'{ind}g{s[1]} := {tx(s[2])}\n'
    if k=='poke': return f'{ind}__poke{s[1]}({ta(s[2])}, {tx(s[3])})\n'
    if k=='atom': return f'{ind}{s[2]} := __{s[1]}(buf + {s[3]}, '+(tx(s[4])+', ' if s[1]=='cmpxchg' else '')+f'{tx(s[5])})\n'
    if k=='mem':
        if s[1]=='cpy': return f'{ind}__memcpy(buf + {s[2]}, buf + {s[3]}, {s[4]})\n'
        if s[1]=='cpy64': return f'{ind}__memcpy64(buf + {s[2]}, buf + {s[3]}, {s[4]//8})\n'
        if s[1]=='set': return f'{ind}__memset(buf + {s[2]}, {tx(s[5])}, {s[4]})\n'
        return f'{ind}__memset32(buf + {s[2]}, {tx(s[5])}, {s[4]//4})\n'
    if k=='if': return f'{ind}if {tx(s[1])} {{\n'+''.join(ts(x,ind+'    ') for x in s[2])+(f'{ind}}} else {{\n'+''.join(ts(x,ind+'    ') for x in s[3]) if s[3] else '')+f'{ind}}}\n'
    if k=='loop': return f'{ind}alloc {s[1]} := 0\n{ind}loop {s[1]} < {s[2]} {{\n{ind}    {s[1]} := {s[1]} + 1\n'+''.join(ts(x,ind+'    ') for x in s[3])+f'{ind}}}\n'
    if k=='ret': return f'{ind}return {tx(s[1])}\n'
buf=bytearray(BUF); g=[1,-2,3,1<<40]; steps=[0]
class Ret(Exception): pass
class Slow(Exception): pass
def ev(e,V):
    steps[0]+=1
    if steps[0]>200000: raise Slow
    k=e[0]
    if k=='v': return V[e[1]]
    if k=='n': return e[1]
    if k=='g': return g[e[1]]
    if k=='b':
        a=ev(e[2],V); b=ev(e[3],V); o=e[1]
        if o=='+': return s64(a+b)
        if o=='-': return s64(a-b)
        if o=='*': return s64(a*b)
        if o=='&': return a&b
        if o=='|': return a|b
        if o=='^': return a^b
        if o=='<<': return s64(a<<(b&63))
        if o=='>>': return a>>(b&63)
        if o=='lsr': return s64((a&M)>>(b&63))
        if o=='udiv': return s64((a&M)//(b&M))
        if o=='umod': return s64((a&M)%(b&M))
        if o=='mulhi': return s64((a&M)*(b&M)>>64)
        q=abs(a)//abs(b); q=-q if (a<0)!=(b<0) else q
        return s64(q) if o=='//' else s64(a-q*b)
    if k=='c':
        a=ev(e[2],V); b=ev(e[3],V); o=e[1]
        return int({'<':a<b,'<=':a<=b,'>':a>b,'>=':a>=b,'==':a==b,'!=':a!=b,'ult':(a&M)<(b&M)}[o])
    if k=='l':
        a=ev(e[2],V)
        if e[1]=='and': return int(bool(a) and bool(ev(e[3],V)))
        return int(bool(a) or bool(ev(e[3],V)))
    if k=='t': return ev(e[2],V) if ev(e[1],V) else ev(e[3],V)
    if k=='u':
        a=ev(e[2],V); return s64(-a) if e[1]=='-' else ~a if e[1]=='~' else int(a==0)
    if k=='p': o=ad(e[2],V); return s64(int.from_bytes(buf[o:o+e[1]//8],'little'))
    if k=='call': return run(e[1],[ev(x,V) for x in e[2]])
def ad(a,V): return a[1]+(0 if a[2] is None else ev(a[2],V)*a[3])
def ex(s,V):
    k=s[0]
    if k in('alloc','set'): V[s[1]]=ev(s[2],V)
    elif k=='gset': g[s[1]]=ev(s[2],V)
    elif k=='poke': o=ad(s[2],V); v=ev(s[3],V); n=s[1]//8; buf[o:o+n]=(v&((1<<s[1])-1)).to_bytes(n,'little')
    elif k=='atom':
        o=s[3]; x=ev(s[4],V) if s[1]=='cmpxchg' else 0; y=ev(s[5],V); old=s64(int.from_bytes(buf[o:o+8],'little'))
        new=s64(old+y) if s[1]=='xadd' else y if s[1]=='xchg' or old==x else old
        buf[o:o+8]=(new&M).to_bytes(8,'little'); V[s[2]]=old
    elif k=='mem':
        v=ev(s[5],V) if s[1] in('set','set32') else 0
        if s[1]=='cpy':
            for i in range(s[4]): buf[s[2]+i]=buf[s[3]+i]
        elif s[1]=='cpy64': n=s[4]//8*8; buf[s[2]:s[2]+n]=buf[s[3]:s[3]+n]
        elif s[1]=='set': buf[s[2]:s[2]+s[4]]=bytes([v&255])*s[4]
        else: n=s[4]//4; buf[s[2]:s[2]+4*n]=(v&0xffffffff).to_bytes(4,'little')*n
    elif k=='if':
        for x in (s[2] if ev(s[1],V) else s[3]): ex(x,V)
    elif k=='loop':
        V[s[1]]=0
        while V[s[1]]<s[2]:
            V[s[1]]+=1
            for x in s[3]: ex(x,V)
    elif k=='ret': raise Ret(ev(s[1],V))
def run(i,args):
    V=dict(zip(procs[i].params,args))
    try:
        for s in procs[i].body: ex(s,V)
    except Ret as r: return r.args[0]
out=[]; calls=[]
print('alloc buf := 0'); 
for i,v in enumerate(g): print(f'alloc g{i} := {lit(v)}')
src=[]
CIRCLES=len(sys.argv)>3
def text(i): p=procs[i]; return f'proc p{i}('+', '.join(p.params)+') {\n'+''.join(ts(s,'    ') for s in p.body)+'}\n'
while len(procs)<PROCS:
    first=len(procs); ring=CIRCLES and R.random()<.6
    many=R.randrange(1,5) if ring else 1
    for _ in range(many):
        p=P(); p.np=R.randrange(1,5) if ring else R.randrange(0,8); p.params=[f'a{i}' for i in range(p.np)]; procs.append(p)
    for p in procs[first:]:
        def gen():
            G0=G(p.np)
            if ring: G0.circle=list(range(first,first+many)); G0.fixed.add('a0'); G0.calls=R.choice([1,1,2,3])
            return G0
        held=procs[first:]; G0=gen()
        if not ring: del procs[first:]
        start=[]
        if ring:
            G1=G(p.np); G1.calls=0; start=[('if',('c','<=',('v','a0'),('n',0)),[('ret',G1.e(2))],[])]
        p.body=start+G0.block(0,R.choice([0,0,0,1,2]) if ring else R.choice([0,1,2,4,8]))
        p.body.append(('ret',gen().e(1 if ring else 0)))
        if not ring: procs.extend(held)
    keep=(bytes(buf),list(g)); res=[]
    try:
        for i in range(first,first+many):
            for _ in range(3):
                a=[num() for _ in range(procs[i].np)]
                if ring: a[0]=R.randrange(0,9)
                steps[0]=0; res.append((i,a,run(i,a),))
                res[-1]=res[-1]+(sum(buf[k]*(k*7+1) for k in range(BUF)),list(g))
    except (Slow,RecursionError): del procs[first:]; buf[:]=keep[0]; g[:]=keep[1]; continue
    for i in range(first,first+many): src.append(text(i))
    for i,a,r,cs,gs in res: calls.append((i,a)); out.append(f'p{i} {r}\nsum {cs}\ng {s64(gs[0]^gs[1]^gs[2]^gs[3])}')
print('\n'.join(src))
print('''proc check_sum() {
    alloc s := 0
    alloc k := 0
    loop k < %d { s := s + __peek8(buf + k) * (k * 7 + 1) k := k + 1 }
    return s
}
proc main() {
    buf := __syscall(9, 0, 4096, 3, 34, -1, 0)'''%BUF)
for i,a in calls: print(f'    show("p{i}", p{i}('+', '.join(lit(x) for x in a)+'))\n    show("sum", check_sum())\n    show("g", g0 ^ g1 ^ g2 ^ g3)')
print('    return 0\n}')
sys.stderr.write('\n'.join(out)+'\n')
