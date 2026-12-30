import subprocess,sys,os
OMG=sys.argv[1]
pre='import "std/math" as math\nimport "std/list" as list\nalloc top := 1\nproc g(p) { return p }\nclass K { alloc a := 1 }\n'
post='\nalloc later := 1\nproc below() { return 2 }\nclass Low { alloc b := 2 }\n'
bodies='''emit math.nothing_there
emit math.pi
emit math.nope(3)
emit math.nope ?? 5
emit math.nope.more ?? 5
emit nope ?? 5
emit math.floor(2.5)
math.zork := 5
math.zork += 5
proc f() { return x + 1; alloc x := 1 }
proc f() { x := 1; alloc x := 1 }
proc f() { x += 1; alloc x := 1 }
alloc h := proc() { return x; alloc x := 1 }
class C { proc m() { return x; alloc x := 1 } }
class C { static proc m() { return x; alloc x := 1 } }
class C { alloc v := nope }
class C { alloc v := later }
class C extends Low { alloc v := 1 }
class C extends Nope { alloc v := 1 }
class C extends math.Nope { alloc v := 1 }
proc f(a: Nope) { return 1 }
proc f(a: math.Nope) { return 1 }
proc f(): Nope { return none }
alloc z: Nope := 1
alloc z: {Nope} := {}
proc f(math) { return math.nope }
proc f() { alloc math := {nope: 1}; return math.nope }
proc f() { emit math.nope; alloc math := {nope: 1} }
proc f() { return proc() { return math.nope }; alloc math := {nope: 1} }
for math in [1] { emit math.nope }
proc f() { for math in [1] { emit math.nope } }
emit [math.nope for math in [1]]
emit [math.nope for i in [1]]
emit [q for i in [1]]
emit {i: q for i in [1]}
emit {i: i for i in q}
emit later
emit below()
emit Low()
emit top + g(1)
emit f"{nope} {math.nope}"
try { emit nope } except e { emit e.kind + oops }
try { emit 1 } except e: Nope { emit 2 }
try { emit 1 } except e: math.Nope { emit 2 }
try { emit 1 } finally { emit nope }
match nope { 1 { emit 2 } }
match top { nope { emit 2 } }
match top { math.nope { emit 2 } }
defer nope()
proc f() { defer nope() }
proc f() { defer math.nope() }
proc f() { nope }
proc f() { return length }
length
emit args
alloc [a, b] := [1, nope]
[a9, b9] := [1, 2]
alloc {k} := {k: nope}
emit nope is K
emit top is Nope
emit top is math.Nope
loop nope { break }
if nope { emit 1 }
if false { emit nope }
nope := 1
nope[1] := 1
nope.a := 1
g(nope)
g(...nope)
emit [...nope]
emit {...nope}
emit -nope
emit nope ? 1 : 2
emit 1 ? nope : 2
emit 1 ? math.nope : 2
emit nope[1:2]
emit math[1]
emit math
alloc m2 := math
emit self
emit list.map([1], nope)
emit list.map([1], length)
proc f() { proc k() { return x }; alloc x := 1 }
proc f() { proc k() { return x; alloc x := 1 } }
proc f() { return k(); proc k() { return 1 } }
proc f() { return K2(); class K2 { alloc a := 1 } }
import "std/str" as str
import "std/str" as str; emit str.nope
import "std/str" as str; emit str.upper("a")
type T9 := Nope
type T9 := K; alloc z: T9 := K()
alloc z: T8 := K(); type T8 := K
emit K.nope
emit K.a
emit nope?.a
emit math?.nope
emit nope(1)(2)
return nope
raise("A.B", nope)
panic(nope)
facts nope
emit true and nope
emit false and nope
emit top in nope
emit nope not in [1]
emit 1..nope
emit __mod_nope
emit module_file
K.zork := 1
emit math.floor
emit list.List
alloc e: list.Zork := 1'''.split('\n')
def run(src,n):
    f=f'/tmp/w/lo/{os.getpid()}_{n}.omg'; open(f,'w').write(';;;omg\n'+src)
    r=subprocess.run([OMG,'--compile',f,f+'b'],capture_output=True,text=True)
    return (r.stdout+r.stderr).strip().replace(f,'F')
from concurrent.futures import ThreadPoolExecutor
def one(b):
    b2=b.replace('; ','\n') if not b.startswith('emit f"') else b
    out=[]
    for w in (('if %s {\n','}'),('proc around(u) {\nif %s {\n','}\n}')):
        a=run(pre+w[0]%'true'+b2+'\n'+w[1]+post,'a%d'%bodies.index(b)); c=run(pre+w[0]%'false'+b2+'\n'+w[1]+post,'c%d'%bodies.index(b))
        if a!=c: out.append((b,'top' if 'around' not in w[0] else 'proc',a[:200],c[:200]))
    return out
with ThreadPoolExecutor(4) as ex:
    for o in ex.map(one,bodies):
        for x in o: print(x[1],'|',x[0],'\n    live:',x[2].replace('\n',' / '),'\n    left:',x[3].replace('\n',' / '))
