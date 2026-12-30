# conditions of every shape, VM against machine code
import random,subprocess,sys
r=random.Random(int(sys.argv[1])); T=sys.argv[2]
def e(d):
    if d<=0: return r.choice(['p','q','z','false','true','p == 1','q == z','length("ab")','1.0','p in [1]','z == none','""','z < 3','none'])
    k=r.randrange(7); a=lambda:e(d-1-r.randrange(2))
    if k<2: return f'({a()} ? {a()} : {a()})'
    if k==2: return f'({a()} or {a()})'
    if k==3: return f'({a()} and {a()})'
    if k==4: return f'(not {a()})'
    if k==5: return f'({a()} ?? {a()})'
    return f'({a()} == {a()})'
L=[';;;omg']
N=60
for i in range(N):
    c=e(4); c2=e(3)
    L.append(f'proc g{i}(p, q, z) {{\n    if {c} {{ emit "a" }} elif {c2} {{ emit "b" }} else {{ emit "c" }}\n    alloc n := 0\n    loop n < 2 and {e(3)} {{ n += 1 if {e(3)} {{ break }} }}\n    emit n\n    alloc v := {e(3)}\n    emit v ? 1 : 2\n    return {e(4)}\n}}')
L.append('alloc vals := [[], [1], "", "a", 0, 1, 0.0, -0.0, 1.5, none, {}, {a: 1}, true, false]')
L.append('for p in vals { for q in [[], "x", false, -0.0, none] { for z in [1, 0] {')
for i in range(N): L.append(f'try {{ emit type_of(g{i}(p, q, z)) }} except err {{ emit "e" }}')
L.append('} } }')
f=f'/tmp/w/f7/t{sys.argv[1]}.omg'; open(f,'w').write('\n'.join(L)+'\n')
o=[subprocess.run([T+'/omg']+a+[f],capture_output=True,text=True) for a in (['--vm'],[])]
a,b=o
if a.stdout!=b.stdout or a.returncode!=b.returncode: print('DIFF',sys.argv[1],a.stderr[:300],b.stderr[:200])
