# `match` with tests and conditions beside the same as if/elif: both have to do the same things in the same order.
import random,sys
R=random.Random(int(sys.argv[1])); r=R.random
VALS=['0','1','-1','5','2.5','-0.0','"a"','"b"','""','"abc"','none','true','false','[]','[1, 2]','["a"]','{}','{a: 1}','{name: "n", r: 2}','Circle(1)','Circle(2)','Ring(1)','Num(3)','Num(4)','to_bytes([1, 2])','greet','Circle','9223372036854775807','(proc(x) { return x })']
TYPES=['Int','Float','String','Bool','List','Dict','Proc','None','Circle','Ring','Num','Shape','Named','Key','Words','Maybe','Counts','zoo.Pet','Bytes']
CONDS=['yes(%d)','no(%d)','yes(%d) and no(0)','c.r > %d','[%d] != []','%d in [1, 2]','{a: %d}.a > 0','not no(%d)','(yes(%d) ? 1 : 0)']
def val():
    x=r()
    if x<.45: return R.choice(VALS)
    if x<.8: return 'v(%d, %s)'%(R.randrange(9),R.choice(VALS))
    if x<.86: return 'f(1, w: %s)'%R.choice(VALS)
    if x<.9: return '[x for x in [%s, %s]]'%(R.choice(VALS),R.choice(VALS))
    if x<.93: return 'inner(%s)'%R.choice(VALS)
    if x<.96: return '(%s ?? %s)'%(R.choice(VALS),R.choice(VALS))
    return 'v(3, %s) == %s'%(R.choice(VALS),R.choice(VALS)) if 0 else '(%s == %s)'%(R.choice(VALS),R.choice(VALS))
def test():
    x=r()
    if x<.3:
        v=val(); v='('+v+')' if v[0]=='{' else v
        return v, '== ('+v+')'
    if x<.55: t=R.choice(['==','!=','<','<=','>','>='])+' '+val(); return t,t
    if x<.75:
        s=R.choice(['1..9','v(1, 0)..v(2, 6)','[1, "a", none]','"abc"','{a: 1, "1": 2}','[%s, %s]'%(val(),val()),'-1..=5','Num(3)','[x for x in 0..5 if x != 1]',val()])
        t=R.choice(['in','not in'])+' '+s; return t,t
    t=R.choice(['is','is','is not'])+' '+R.choice(TYPES+[]); return t,t
def cond():
    c=R.choice(CONDS); return c%R.randrange(4)
def body(i,d):
    x=r()
    if x<.6 or d>1: return ['return %d'%i]
    if x<.7: return ['say("in %d")'%i]
    if x<.8: return ['s := %s'%R.choice(VALS),'say(s)']
    a,b=match(d+1); return ('M',a,b)
def match(d):
    subj=R.choice(['x','x','x','v(0, x)','[x][0]','{k: x}.k'])
    n=R.randrange(1,6); m=['match %s {'%subj]; e=[]; name='q%d'%R.randrange(10**6)
    e.append('alloc %s := %s'%(name,subj)); first=True
    for i in range(n):
        ts=[test() for _ in range(R.choice([1,1,1,2,2,3]))]; c=cond() if r()<.35 else None
        b=body(i,d)
        ml,el=(b[1],b[2]) if isinstance(b,tuple) else (b,b)
        nl=r()
        sep=', ' if nl<.8 else ',\n        '
        m.append('    case '+sep.join(t[0] for t in ts)+(',' if c is None and r()<.1 else '')+((' if ' if nl<.9 else '\n        if ')+c if c else '')+' {'); m+=['        '+l for l in ml]; m.append('    }')
        t=' or '.join('(%s %s)'%(name,t[1]) for t in ts); t='('+t+')' if len(ts)>1 else t
        e.append(('if ' if first else '} elif ')+t+(' and (%s)'%c if c else '')+' {'); e+=['    '+l for l in el]; first=False
    if r()<.5: m+=['    else {','        say("else")','    }']; e+=['} else {','    say("else")']
    m.append('}'); e.append('}')
    return m,e
print('''type Shape := Circle | Ring
type Key := Int | String
interface Named { proc name(): String }
class Pet { }
''' if 0 else open('/tmp/w/cs/head.omg').read())
N=int(sys.argv[2]) if len(sys.argv)>2 else 12
for k in range(N):
    a,b=match(0)
    print('proc m%d(x) {\n    alloc s := 0\n%s\n    return ["after", s]\n}'%(k,'\n'.join('    '+l for l in a)))
    print('proc e%d(x) {\n    alloc s := 0\n%s\n    return ["after", s]\n}'%(k,'\n'.join('    '+l for l in b)))
    print('both(%d, m%d, e%d)'%(k,k,k))
print('emit f"{runs} runs, {bad} wrong, {errors} errors"')
