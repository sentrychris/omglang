# Names and keys that are called like the nodes of the syntax tree, in every place where a name may stand.
# kt.py OMG [SRC]: what differs from the same program with the name zzz.
import re,sys,subprocess,os,tempfile
from concurrent.futures import ThreadPoolExecutor
omg=sys.argv[1]; root=sys.argv[2] if len(sys.argv)>2 else '/tmp/m14'
src=''.join(open(root+'/src/'+f).read() for f in ('compiler.omg','types.omg','flow.omg','diagnostics.omg'))
kinds=sorted(set(re.findall(r'\["([a-z_]+)", ',src))|set(re.findall(r'(?:\[0\]|kind|tag) == "([a-z_]+)"',src))|set(re.findall(r'"([a-z_]+)"',' '.join(re.findall(r'\[0\] in \[([^\]]*)\]',src)))))
K='zzz'
T={
'key':'alloc a := 5\nalloc t := {"K": 5, b: 2}\nalloc t2 := {"K": none}\nalloc t3 := {"K": [1, a]}\nalloc t4 := {"K": {"K": a}}\nemit [t["K"], t2["K"], t3["K"], t4["K"]["K"]]\nt["K"] := 7\nt["K"] += 1\nemit t["K"]\nemit {"K": a + 1}["K"]',
'keyproc':'alloc t := {"K": proc(x) { return x + 1 }, c: 1}\nemit t["K"](1)\nalloc u := {"K": proc() { import "m.omg" as m\n return m.up() }}\nemit u["K"]()',
'keyinproc':'proc f(a) {\n alloc t := {"K": a, "b": 1}\n if a > 1 { return {"K": a} }\n for k in t { emit t[k] }\n return {"K": {"K": f}}\n}\nemit f(2)["K"]\nemit f(1)["K"]["K"](3)["K"]\nproc g(a): Int { if a { return {"K": 1}["K"] } else { raise("ValueError", {"K": "x"}["K"]) } }\nemit g(true)\ntry { emit g(false) } except e { emit e }',
'keybare':'alloc a := 5\nalloc t := {K: 5, b: 2}\nemit t["K"]\nalloc u := {K: proc() { import "m.omg" as m\n return m.up() }}\nemit u["K"]()\nemit {K: a}["K"]',
'dot':'alloc t := {b: 1}\nt.K := 5\nt.K += 1\nemit t.K\nemit t.K ?? 3\nt.K := proc(x) { return x }\nemit t.K(4)\nalloc u := {K: t.K}\nemit u.K(2)',
'variable':'alloc K := 5\nK += 1\nK := K * 2\nemit K\nemit [K, K]\nproc f() { return K + 1 }\nemit f()\nif K > 1 { alloc q := K\n emit q }\nemit f"{K}"\nalloc [a, b] := [K, 1]\n[K, a] := [a, 2]\nemit K',
'local':'proc f() { alloc K := 5\n K += 1\n proc g() { K += 1\n return K }\n emit g()\n emit K\n alloc [x, y] := [K, 1]\n [K, x] := [1, 2]\n return [K, x, y] }\nemit f()',
'param':'proc f(K, x := 2) { K += 1\n return K + x }\nemit f(1)\nemit f(1, 1)\nproc g(x, K := proc() { return 7 }) { return K() }\nemit g(1)\nproc h(K: Int = 3): Int { return K }\nemit 1'.replace('proc h(K: Int = 3): Int { return K }\n','proc h(K: Int := 3): Int { return K }\nemit h()\nemit h(1)\n'),
'proc':'proc K(n) { if n <= 0 { return 0 }\n return n + K(n - 1) }\nemit K(3)\nalloc k := K\nemit k(2)\nproc f() { proc K() { return 8 }\n return K() }\nemit f()\nemit [K(1)] + [K(2)]',
'for':'for K in [1, 2] { emit K }\nfor K, v in {a: 1} { emit K + ("" + v) }\nemit [K + 1 for K in [1, 2] if K > 1]\nemit {"" + K: K for K in [1, 2]}\nproc f() { for K in 0..2 { emit K } }\nf()',
'class':'class K { alloc a := 1\n proc get() { return self.a } }\nalloc o := K()\nemit o.get()\nemit o is K\nclass B extends K { proc more() { return super.get() + 1 } }\nemit B().more()\nproc f(x: K): K { return x }\nemit f(o).a',
'field':'class A { alloc K := 1\n static alloc S := 3\n proc get() { return self.K }\n proc set(v) { self.K := v\n self.K += 1 } }\nalloc o := A()\nemit o.get()\no.set(4)\nemit o.K\nemit A().K',
'fieldtyped':'class A { alloc K: Int := 1\n alloc other: [Int] := [2] }\nalloc o := A()\nemit o.K\ntry { o.K := "x" } except e: TypeError { emit "TypeError" }\no.K := 2\nemit o.K',
'method':'class A { alloc v := 1\n proc K(x) { return self.v + x }\n proc two() { return self.K(1) + self.K(2) } }\nemit A().K(1)\nemit A().two()\nclass B extends A { proc K(x) { return super.K(x) * 2 } }\nemit B().two()',
'static':'class A { static alloc K := 1\n static proc up() { A.K += 1\n return A.K } }\nemit A.up()\nemit A.K\nclass B { static proc K(x) { return x } }\nemit B.K(3)',
'alias':'import "m.omg" as K\nemit K.up()\nemit K.n\nproc f() { return K.up() }\nemit f()',
'member':'import "k_K.omg" as m\nemit m.K\nemit m.f_K()\nproc f() { return m.K }\nemit f()',
'match':'proc f(v) { match v { case "K" { return 1 }\n case 5 { return 2 }\n default { return 3 } } }\nemit [f("K"), f(5), f(6)]'.replace('default','else'),
'except':'try { raise("ValueError", "x") } except K { emit K }\ntry { raise("ValueError", "x") } except K: TypeError { emit 1 }\nproc f() { try { raise("ValueError", "x") } except K { return "" + K } }\nemit f()',
'typed':'alloc K: Int := 1\nK := 2\nproc f(): Int { alloc K: Int? := none\n K := 4\n return K }\nemit K + f()\ntype T_K := Int\nproc g(x: T_K) { return x }\nemit g(4)',
'type':'type K := [Int]\nproc g(x: K): K { return x }\nemit g([4])\nalloc q: K := [1]\nemit q',
'interface':'interface I { proc K(x) }\nclass A { proc K(x) { return x } }\nproc f(o: I) { return o.K(3) }\nemit f(A())\ntry { emit f(5) } except e: TypeError { emit "TypeError" }',
'defer':'proc f() { defer { emit {"K": 1}["K"] }\n alloc K := 3\n defer emit_(K)\n return K }\nproc emit_(K) { emit K }\nemit f()',
'closure':'proc f(K) { alloc made := []\n for i in 0..3 { append(made, proc() { K += i\n return K }) }\n return [m() for m in made] }\nemit f(1)',
'loop':'alloc K := 0\nloop K < 3 { K += 1\n if K == 2 { continue }\n emit K }\nproc f() { alloc K := 0\n loop true { K += 1\n if K > 5 { break } }\n return K }\nemit f()',
}
tmp=tempfile.mkdtemp(prefix='kt'); open(tmp+'/m.omg','w').write(';;;omg\nemit "m runs"\nalloc n := 0\nproc up() { n += 1\n return n }\n')
def run(a):
    try: x=subprocess.run(a,capture_output=True,text=True,errors='replace',timeout=20,cwd=tmp,stdin=subprocess.DEVNULL)
    except subprocess.TimeoutExpired: return (-1,'slow','')
    return x.returncode,x.stdout,x.stderr
def one(t,k):
    w=re.sub(r'(?<![A-Za-z])K(?![A-Za-z])',k,T[t]); f='%s/%s_%s.omg'%(tmp,t,k); open(f,'w').write(';;;omg\n'+w+'\n')
    if t=='member': open('%s/k_%s.omg'%(tmp,k),'w').write(';;;omg\nalloc %s := 5\nproc f_%s() { return %s }\n'%(k,k,k))
    r=[run([omg,f]),run([omg,'--vm',f]),run([omg,'--check',f]),run([omg,'--fmt','--check',f])]
    j=f[:-4]+'.js'; e=run([omg,'--emit-js',f,j]); r.append(run(['node',j]) if e[0]==0 else e)
    return [(c,'' if i==3 else re.sub(r'\b%s\b'%k,K,o),e) for i,(c,o,e) in enumerate(r)]
ways=['x64','vm','check','fmt','js']
names=[k for k in kinds if k not in ('n','m','f','g','o','t','u','a','b','x','v')]
with ThreadPoolExecutor(4) as p:
    base={t:p.submit(one,t,K) for t in T}; base={t:b.result() for t,b in base.items()}
    for t,b in base.items():
        if b[0][0] or b[1][:2]!=b[0][:2] or b[4][:2]!=b[0][:2] or b[2][0]: print('BASE',t,[(x[0],x[1][-100:],x[2][:200]) for x in b])
    only=sys.argv[3].split(',') if len(sys.argv)>3 else list(T)
    jobs=[(t,k,p.submit(one,t,k)) for t in only for k in names]
    refused={}; bad=0
    for t,k,j in jobs:
        r=j.result(); b=base[t]
        errs={(re.findall(r'^(\w+): ([^\n]*)',x[2],re.M) or [('','')])[-1] for x in (r[0],r[1],r[4])}
        if all(x[0] and re.match(r'(SyntaxError|UndefinedIdentError|TypeError)',x[2]) and 'Traceback' not in x[2] for x in (r[0],r[1],r[4])):
            refused.setdefault((t,re.sub(r'\b%s\b'%re.escape(k),'K',sorted(errs)[0][1])[:70]),[]).append(k); continue
        d=[ways[i] for i in range(5) if r[i][:2]!=b[i][:2]]
        if d: bad+=1; print('DIFFERS',t,k,d,[(r[i][0],r[i][1][-60:],r[i][2][-160:]) for i in range(5) if ways[i] in d][0])
print(len(names),'names',len(jobs),'programs',bad,'differ')
for (t,e),k in sorted(refused.items()): print('refused',t,e,' '.join(k) if len(k)<60 else len(k))
