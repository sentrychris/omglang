"""wide.py SEED: procs with up to several hundred variables and programs with thousands of global ones; loops with many counters, tests that follow each other, neighbours in lists"""
import random,sys
R=random.Random(int(sys.argv[1])); r=R.randrange; pick=R.choice
ch=lambda p: R.random()<p
NG=pick([3,30,120,600,2100,4200,6000]); 
kinds=['i','i','i','f','s','l','d']
def value(k):
    if k=='i': return str(pick([0,1,-1,2,r(1000),r(70000),r(1<<33),-r(1<<33),4095,4096,65535,65536,1<<31]))
    if k=='f': return repr(pick([0.0,1.0,-1.5,R.random()*100,float(r(1000))]))
    if k=='s': return '"%s"'%pick(['','a','bc','x'*r(20)])
    if k=='l': return '[%s]'%', '.join(str(r(100)) for _ in range(4+r(5)))
    return '{a: %d, b: %d}'%(r(100),r(100))
out=[';;;omg','proc h(x, v) { return (x * 33 + v) & 0xffffffff }',
 'proc hs(x, s) { x := h(x, length(s))  if length(s) > 0 { x := h(x, ascii(s[0])) }  return x }',
 'proc hf(x, f) { if f != f { return h(x, 7) }  if f > 1e15 or f < -1e15 { return h(x, 9) }  return h(x, int(f * 16.0) & 0xffff) }',
 'proc hl(x, l) { for v in l { x := h(x, v & 0xffff) }  return h(x, length(l)) }']
G=[]
for i in range(NG):
    k=pick(kinds); G.append(('g%d'%i,k)); out.append('alloc g%d := %s'%(i,value(k)))
class P: pass
def gen(pi):
    p=P(); nl=pick([2,8,14,20,33,60,130,260,300,600]); npar=r(9)
    V=[('p%d'%i,'i') for i in range(npar)]; body=[]
    for i in range(nl):
        k=pick(kinds); V.append(('v%d'%i,k)); 
        body.append('    alloc v%d := %s'%(i,value(k) if ch(.8) or k!='i' else 'p%d'%r(npar) if npar else '3'))
    hot=R.sample(V,min(len(V),12))
    if len(V)>30: hot+=[v for v in V[-6:]]
    counters=[]
    def var(k,glob=.2,write=False):
        for _ in range(60):
            n,t=pick(G) if ch(glob) else pick(hot) if ch(.7) else pick(V)
            if t==k: return n
        return {'i':'gi','f':'gf','s':'gs','l':'gl','d':'gd'}[k]
    def ie(d):
        c=r(16)
        if d<=0 or c<4: return pick(counters) if counters and ch(.4) else var('i')
        if c<5: return str(pick([0,1,2,3,7,8,16,255,4095,4096,4097,65535,-1,-4096,1<<40]))
        if c<8: return '(%s %s %s)'%(ie(d-1),pick(['+','-','&','|','^']),ie(d-1))
        if c<9: return '((%s & 0xffff) * (%s & 0xfff))'%(ie(d-1),ie(d-1))
        if c<10: return '(%s %s %d)'%(ie(d-1),pick(['<<','>>']),r(12))
        if c<11: return '(%s %s %d)'%(ie(d-1),pick(['%','//']),pick([1,2,3,8,10,100,-3]))
        if c<13: 
            l=var('l'); i=pick(['0','1','2','3',pick(counters)+' & 3' if counters else '1'])
            return pick(['%s[%s]'%(l,i),'(%s[0] + %s[1])'%(l,l),'(%s[%s] - %s[3])'%(l,i,l)])
        if c<14: return '%s["%s"]'%(var('d'),pick('ab'))
        if c<15: return '(%s ? %s : %s)'%(cond(d-1),ie(d-1),ie(d-1))
        return 'length(%s)'%var(pick('sl'))
    def fe(d):
        if d<=0 or ch(.4): return var('f')
        return pick(['(%s + %s)','(%s - %s)','(%s * 0.5 + %s)'])%(fe(d-1),fe(d-1))
    def cond(d):
        c=r(8)
        if c<4: return '%s %s %s'%(ie(d),pick(['<','<=','>','>=','==','!=']),pick(['0','0','1',ie(d),'-1','4096']))
        if c<5: return '%s %s %s'%(fe(d),pick(['<','>','==']),pick(['0.0',fe(d)]))
        if c<6: return '%s == %s'%(var('s'),pick(['""','"a"',var('s')]))
        if d<=0: return '%s != 0'%var('i')
        return '(%s %s %s)'%(cond(d-1),pick(['and','or']),cond(d-1))
    def wr(n,e): return '%s := (%s) & 0xffffffffff'%(n,e) if ch(.7) else '%s := ((%s) & 0xffffffff) - 2147483648'%(n,e)
    def st(ind,d):
        c=r(20); t='    '*ind
        if c<6: body.append(t+wr(var('i'),ie(2)))
        elif c<7: body.append(t+'%s := %s'%(var('f'),fe(2)))
        elif c<8: 
            s=var('s'); body.append(t+'%s := length(%s) > 30 ? "" : %s + "%s"'%(s,s,s,pick('xyz')))
        elif c<10: 
            l=var('l'); body.append(t+pick(['%s[%d] := (%s) & 0xffff'%(l,r(4),ie(1)),'%s[0] := %s[1]\n%s%s[1] := %s[2]'%(l,l,t,l,l),'%s[2] := 0\n%s%s[3] := 0'%(l,t,l),
              '%s := [%s, %s, 0, 0]'%(l,'('+ie(1)+') & 0xfff','('+ie(1)+') & 0xfff')]))
        elif c<11: body.append(t+'%s["%s"] := (%s) & 0xffff'%(var('d'),pick('ab'),ie(1)))
        elif c<12:   # one value beside three others
            a=var('i'); body.append(t+'if %s < %s { %s } elif %s == %s { %s } else { %s }'%(a,(b:=ie(0)),wr(var('i'),ie(1)),a,b,wr(var('i'),ie(1)),wr(var('i'),ie(1))))
        elif c<13: a,b=var('i'),var('i'); body.append(t+'%s := 0  %s := 0'%(a,b))
        elif c<14: body.append(t+'%s, %s := %s, %s'%((a:=var('i')),(b:=var('i')),b,a) if False else t+'x := h(x, (%s) & 0xffff)'%ie(2))
        elif d>0 and c<17:
            body.append(t+'if %s {'%cond(1)); [st(ind+1,d-1) for _ in range(r(4)+1)]
            if ch(.5): body.append(t+'} else {'); [st(ind+1,d-1) for _ in range(r(3)+1)]
            body.append(t+'}')
        elif d>0:
            k=len(counters); n='c%d_%d'%(pi,len(body)); down=ch(.2)
            if ch(.5): body.append(t+'for %s in 0..%d {'%(n,r(6)+1)); counters.append(n); [st(ind+1,d-1) for _ in range(r(5)+1)]
            else:
                extra=['e%d_%d'%(len(body),j) for j in range(r(8))]
                for j,e in enumerate(extra): body.append(t+'alloc %s := %d'%(e,r(9)))
                body.append(t+'alloc %s := %d'%(n,r(7)+1 if down else 0)); counters.append(n); counters.extend(extra)
                body.append(t+'loop %s %s {'%(n,'> 0' if down else '< %d'%(r(7)+1))); [st(ind+1,d-1) for _ in range(r(5)+1)]
                for j,e in enumerate(extra): body.append(t+'    %s += %s'%(e,pick(['1','2','-1','-3',e+' & 3', pick(extra)+' & 7',n])))
                body.append(t+'    %s %s 1'%(n,'-=' if down else '+=')); 
            del counters[k:]; body.append(t+'}')
        else: body.append(t+wr(var('i'),ie(1)))
    body.append('    alloc x := 1')
    for _ in range(4+r(12)): st(1,3)
    sums=[]
    for n,k in (V if ch(.7) else hot):
        sums.append('    x := %s'%{'i':'h(x, %s & 0xffff)','f':'hf(x, %s)','s':'hs(x, %s)','l':'hl(x, %s)','d':'h(x, %s["a"])'}[k]%n)
    out.append('proc f%d(%s) {\n%s\n%s\n    return x\n}'%(pi,', '.join('p%d'%i for i in range(npar)),'\n'.join(body),'\n'.join(sums)))
    return npar
out.append('alloc gi := 5\nalloc gf := 1.5\nalloc gs := "s"\nalloc gl := [1, 2, 3, 4]\nalloc gd := {a: 1, b: 2}')
n=1+r(3); ps=[gen(i) for i in range(n)]
for t in range(3):
    for i in range(n): out.append('try { emit f%d(%s) } except e { emit e[0:str_find(e, ":")] }'%(i,', '.join(str(pick([0,1,r(100),-r(100),1<<35])) for _ in range(ps[i]))))
out.append('alloc x := 1')
for n_,k in (G if NG<700 else R.sample(G,400)+G[-40:]): out.append('x := %s'%({'i':'h(x, %s & 0xffff)','f':'hf(x, %s)','s':'hs(x, %s)','l':'hl(x, %s)','d':'h(x, %s["a"])'}[k]%n_))
out.append('emit x'); print('\n'.join(out))
