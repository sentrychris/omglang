import subprocess,time,sys
S={
'elif':lambda n:'proc f(x) {\n    if x == 0 { return 0 }'+''.join(' elif x == %d { return "a%d" }'%(i,i) for i in range(1,n))+'\n}\nemit f(7)',
'match':lambda n:'proc f(x) {\n    match x {\n'+''.join('        case %d { return "a%d" }\n'%(i,i) for i in range(n))+'    }\n}\nemit f(7)',
'procs':lambda n:''.join('proc f%d(x) { return %s }\n'%(i,'f%d(x + 1)'%(i+1) if i<n-1 else 'x') for i in range(n))+'emit f0(7)',
'chain_vars':lambda n:'alloc a0 := 1\n'+''.join('alloc a%d := a%d + 1\n'%(i,i-1) for i in range(1,n))+'emit a%d'%(n-1),
'globals_dict':lambda n:'alloc d := {}\n'+''.join('d.k%d := %d\n'%(i,i) for i in range(n))+'emit length(d)',
'dict':lambda n:'alloc d := {'+', '.join('k%d: %d'%(i,i) for i in range(n))+'}\nemit d.k3',
'list':lambda n:'alloc d := ['+', '.join(['1','"a"','2.5','[1]'][i%4] for i in range(n))+']\nemit d[3]',
'nest':lambda n:'proc f(x) {\n'+'if x > 1 {\n'*min(n//20,200)+'x += 1\n'*(n)+'}\n'*min(n//20,200)+'return x\n}\nemit f(7)',
'loops':lambda n:'proc f(x) {\n'+''.join('for i in 0..x { x := i > 3 ? "a" : x }\n' for i in range(n))+'return x\n}\nemit f(1)',
'calls_union':lambda n:'proc g(x) { return x }\n'+''.join('alloc v%d := g(%s)\n'%(i,['1','"a"','[1]','{a: 1}','none'][i%5]) for i in range(n))+'emit v3',
'fields':lambda n:'class C { proc init() { '+' '.join('self.f%d := %d'%(i,i) for i in range(n))+' } }\nalloc c := C()\n'+''.join('c.f%d := c.f%d\n'%(i,(i*7)%n) for i in range(n))+'emit c.f1',
'classes':lambda n:'class C0 { proc m0() { return 0 } }\n'+''.join('class C%d extends C%d { proc m%d() { return self.m%d() } }\n'%(i,i-1 if i%50 else 0,i,i-1 if i%50 else 0) for i in range(1,n))+'emit C%d().m0()'%(n-1),
'lambdas':lambda n:'alloc fs := []\n'+''.join('append(fs, proc(x) { return x + %d })\n'%i for i in range(n))+'emit fs[3](1)',
'texts':lambda n:'alloc s := ""\n'+''.join('s := s + "a%d"\n'%i for i in range(n))+'emit length(s)',
'or':lambda n:'proc f(x) { if '+' or '.join('x == %d'%i for i in range(n))+' { return 1 } return 0 }\nemit f(7)',
'plus':lambda n:'proc f(x) { return '+' + '.join('x' for i in range(n))+' }\nemit f(7)',
'fstr':lambda n:'proc f(x) { return f"'+' '.join('{x}' for i in range(n))+'" }\nemit f(7)',
'trys':lambda n:''.join('try { emit [1][%d] } except e { }\n'%i for i in range(n)),
'closures':lambda n:'proc f(x) {\n'+''.join('alloc v%d := x\nproc g%d() { return v%d }\n'%(i,i,i) for i in range(n))+'return g3()\n}\nemit f(1)',
}
T=sys.argv[1]; ways=sys.argv[2].split(','); ns=[int(x) for x in sys.argv[3].split(',')]
for k,f in S.items():
    for w in ways:
        t=[]
        for n in ns:
            open('sc.omg','w').write(f(n)+'\n')
            a=time.time()
            try: p=subprocess.run([T,w,'sc.omg']+(['sc.out'] if w not in('--check','--vm') else []),capture_output=True,timeout=20,text=True); rc=p.returncode
            except subprocess.TimeoutExpired: rc='timeout'
            t.append(round(time.time()-a,2))
            if rc and w!='--vm': t.append((rc,(p.stdout+p.stderr)[-80:] if rc!='timeout' else ''))
            if rc=='timeout': break
        flag=len(t)>1 and all(isinstance(x,float) for x in t) and t[-1]>0.4 and t[-1]/max(t[-2],.01)>2.9
        if flag or any(isinstance(x,tuple) for x in t): print(k,w,t,flush=True)
