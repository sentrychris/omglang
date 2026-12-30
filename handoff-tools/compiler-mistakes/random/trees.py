"""trees.py SEED: loops with trees of tests on a variable, in every shape I can think of"""
import random,sys
R=random.Random(int(sys.argv[1])); r=R.randrange; pick=R.choice
ch=lambda p: R.random()<p
BIG=[0,1,-1,2**31-1,2**31,-2**31,2**63-1,-2**63+1,2**62,-2**62,2**32,255,256]
def lit(n): return str(n) if n>=0 else '(%d)'%n if n>-2**63 else '(-9223372036854775807 - 1)'
class G:
    def __init__(s,name,base,width,deep): s.v=name; s.b=base; s.w=width; s.n=0; s.deep=deep
    def const(s,lo,hi): 
        if ch(.05): return pick(BIG)
        return r(lo,hi+1) if hi>=lo else lo
    def test(s,lo,hi):
        c=s.const(lo,hi); op=pick(['<','<','<=','>','>=','==','!=']); v=s.v
        t='%s %s %s'%((v,op,lit(c)) if ch(.8) else (lit(c),op,v))
        k=r(20)
        if k==0: t='not (%s)'%t
        elif k==1: t='%s and %s'%(t,'%s %s %s'%(v,pick(['<','>','!=']),lit(s.const(lo,hi))))
        elif k==2: t='%s or %s'%(t,'%s %s %s'%(v,pick(['<','>','==']),lit(s.const(lo,hi))))
        elif k==3: t='%s %s %s < %s'%(lit(s.const(lo,hi)),pick(['<','<=']),v,lit(s.const(lo,hi)))
        elif k==4: t='%s and %s'%(t,pick(['n % 3 != 0','acc > 0','n < 1000000','true']))
        elif k==5: t='%s == %s'%(t,pick(['true','false']))
        elif k==6: t='%s %s %s'%(v,op,pick(['k','n & 7',lit(c)+' + 0','%d.5'%(c%99)]))
        return t,c
    def leaf(s,ind,inloop=True):
        s.n+=1; k=r(24); p='    '*ind; i=s.n
        a='acc := (acc * 31 + %d) & 0xffffffff'%i
        if k<10: return p+a+'\n'
        if k==10: return p+a+'\n'+p+'continue\n'
        if k==11: return p+a+'\n'+p+'if n > %d { break }\n'%r(200,3000)
        if k==12: return p+'%s := (%s %s %d)%s\n'%(s.v,s.v,pick(['+','-','^']),r(0,9),pick(['',' & 63',' & 15',' % 31']))
        if k==13: return p+'%s := %s\n'%(s.v,lit(s.b+r(s.w)))
        if k==14: return p+a+'\n'+p+'i += %d\n'%r(0,3)
        if k==15: return p+'acc := (acc + (%s & 0xffff) * %d) & 0xffffffff\n'%(s.v,r(1,9))
        if k==16: return p+'for q in 0..%d { acc := (acc ^ q * %d + (%s & 255)) & 0xffffffff }\n'%(r(1,5),r(1,99),s.v)
        if k==17: return p+'append(got, %s)\n'%s.v+p+'if length(got) > 50 { got := [] }\n'
        if k==18: return p+'text := (text + %d)[-20:]\n'%i
        if k==19: return p+'hits.h%d := (has_key(hits, "h%d") ? hits.h%d : 0) + 1\n'%(i%7,i%7,i%7)
        if k==20: return p+'acc := (acc + side(%s)) & 0xffffffff\n'%s.v
        if k==21: return p+a+'\n'+p+'k := %s\n'%lit(s.b+r(s.w))
        if k==22: return ''.join(s.tree(ind,s.b,s.b+s.w,1)) if s.deep<3 else p+a+'\n'
        return p+pick(['%s := %s\n'%(s.v,x) for x in ('1.5','"text"','none','true','%s'%lit(pick(BIG)))]) if ch(.15) else p+a+'\n'
    def tree(s,ind,lo,hi,d):
        p='    '*ind
        if d==0 or hi<=lo and ch(.7): return s.leaf(ind)
        k=r(10)
        if k==0:   # a row of ==
            o=''
            for j in range(r(1,7)): o+=(p if j==0 else '')+('if ' if j==0 else ' elif ')+'%s == %s {\n'%(s.v,lit(s.const(lo,hi)))+s.leaf(ind+1)+p+'}'
            return o+(' else {\n'+s.tree(ind+1,lo,hi,d-1)+p+'}\n' if ch(.7) else '\n')
        if k==1:   # match
            cs=sorted(set(s.const(lo,hi) for _ in range(r(2,8))))
            o=p+'match %s {\n'%s.v
            for c in cs: o+=p+'    case %s {\n'%lit(c)+s.leaf(ind+2)+p+'    }\n'
            if ch(.7): o+=p+'    else {\n'+s.tree(ind+2,lo,hi,max(0,d-2))+p+'    }\n'
            return o+p+'}\n'
        t,c=s.test(lo,hi)
        c=min(max(c,lo),hi)
        o=p+'if %s {\n'%t+s.tree(ind+1,lo,c,d-1)+p+'}'
        if ch(.85): o+=' else {\n'+s.tree(ind+1,c,hi,d-1)+p+'}\n'
        else: o+='\n'
        if ch(.12): o+=s.tree(ind,lo,hi,d-1)
        return o
def proc(j):
    base=pick([0,0,0,1,5,-10,-3,60,250,1000,2**31-20,-2**31-5,2**62,2**63-40,-2**63+1]); width=pick([8,16,32,64,100,300])
    if base>2**62: width=min(width,30)
    v=pick(['op','op','op','code'])
    g=G(v,base,width,0); how=r(9); o='proc t%d(xs) {\n    alloc acc := %d\n    alloc k := %s\n    alloc got := []\n    alloc text := ""\n    alloc hits := {}\n'%(j,r(100),lit(base+width//2))
    o+='    proc side(x) { %sreturn (x & 1023) + 1 }\n'%pick(['','acc += 1  ','',''])
    body=g.tree(2,base,base+width,pick([2,3,4,5]))
    if ch(.4): body+=g.tree(2,base,base+width,pick([1,2,3]))
    if ch(.3): body='        if n > 5000 { break }\n'+body
    get='xs[%s]'%('i' if ch(.6) else 'i % length(xs)')
    if how<4: o+='    alloc i := 0\n    alloc n := 0\n    loop i < length(xs) {\n        alloc %s := xs[i]\n        i += 1\n        n += 1\n%s    }\n'%(v,body)
    elif how<6: o+='    alloc n := 0\n    alloc i := 0\n    for %s in xs {\n        n += 1\n%s    }\n'%(v,body)
    elif how==6: o+='    alloc n := 0\n    alloc i := 0\n    for %s in %s..%s {\n        n += 1\n%s    }\n'%(v,lit(base),lit(min(base+width+5,2**63-1)),body)
    elif how==7: o+='    alloc n := 0\n    alloc i := 0\n    alloc %s := xs[0]\n    loop n < %d {\n        n += 1\n%s        if type_of(%s) == 2 { %s := xs[(%s & 0xffff) %% length(xs)] } else { %s := xs[n %% length(xs)] }\n    }\n'%(v,r(300,4000),body,v,v,v,v)
    else: o+='    alloc n := 0\n    alloc i := 0\n    loop true {\n        if i >= length(xs) { break }\n        n += 1\n        alloc %s := xs[i]\n        i := i + 1\n%s    }\n'%(v,body)
    o+='    return [acc, n, got, text, hits]\n}\n'
    odd=''
    if ch(.35): odd='if r2(%d) == 0 { return %s }  '%(r(20,400),pick(['1.5','"a"','none','true','[1]','9223372036854775807','-9223372036854775807 - 1','2.0']))
    o+='proc v%d() { %sreturn %s + r2(%d) }\n'%(j,odd,lit(base),width+pick([0,0,3]))
    o+='show(%d, proc() { return t%d([v%d() for _ in 0..%d]) })\n'%(j,j,j,pick([50,400,3000]))*r(1,4)
    return o
print(''';;;omg
alloc rnd := %d
proc r2(n) { rnd := (rnd * 1103515245 + 12345) & 0x7fffffff  return (rnd >> 8) %% n }
proc show(j, f) { try { emit [j, f()] } except e { emit [j, e[0:str_find(e, ":")]] } }
'''%r(1,2**31))
for j in range(8): print(proc(j))
