import itertools,subprocess,sys
T,C=sys.argv[1:3]
K=['none','id(none)','"k"','id("k")','""','1','id(1)','true','1.5','id(1.5)','[1]','id([1])','{a: 1}','length']
D=['{k: 1, a: 2}','{}','{"": 5}','{"none": 6, "1": 7, "true": 8, "1.5": 9}','P()','freeze({k: 1})','[1, 2, 3]','"text"','none','5','to_bytes("ab")']
S=['say(d[K])','say(d[K] ?? "absent")','say(K in d)','say(K not in d)','say(has_key(d, K))','d[K] := 3\n say(d)\n say(d[K])','d[K] += 1\n say(d[K])','d[K] ??= 1\n say(d)','say(dict_delete(d, K))\n say(d)','alloc e := {[K]: 1}\n say(e)','say(dict_keys(d))\n for x in d { say(d[x] ?? K) }','say(d[K:])','say(d[:K])','say(d[0:K])','alloc {a, b} := d\n say([a, b])','alloc [a, b] := d\n say([a, b])','say(length(d))','say(f"{d[K]}")','say("" + K)','say([K, d])','say({q: K})','say({x: 1 for x in [K]})','say(str_find("none", K))','say(int(K))','say(float(K))','say(chr(K))','say(min(K, 1))','say(abs(K))','say(floor(K))','say(list_join([K], ","))','say(K == none)','match K { case none { say("n") }\n case "" { say("empty") }\n case 1 { say("one") }\n else { say("other") } }','raise(K)','raise("ValueError", K)','raise(K, "x")','emit K','emit d','say(value_to_bytes(K))','say(K ?? 5)','if K { say(1) } else { say(0) }','say(not K)','say(hex(K))','say(round(K))']
H=''';;;omg
class P { alloc x := 1 }
proc id(v) { return v }
alloc n := 0
proc say(v) { n += 1
  alloc t := type_of(v)
  if t == 7 { emit "" + n + " proc" } else { emit f"{n} {t} {v}" } }
proc bad(e) { n += 1
  emit "" + n + " " + e[0:str_find(e, ":")] }
'''
def run(a):
    x=subprocess.run(a,capture_output=True,text=True,errors='replace',timeout=60); return x.returncode,x.stdout,x.stderr
bad=0; tot=0
for i,s in enumerate(S):
    o=[];
    for k,d in itertools.product(K,D):
        t=s.replace('K',k)
        o.append('proc t%d() { try { alloc d := %s\n %s } except e { bad(e) } }\nt%d()'%(len(o),d,t,len(o)))
    f='/tmp/w/ops/nk%d.omg'%i
    while True:
        open(f,'w').write(H+'\n'.join(o)+'\n'); v=run([T+'/omg','--vm',f])
        if v[0]==0: break
        import re
        L=(H+'\n'.join(o)).split('\n'); ls=sorted({int(m) for m in re.findall(r'on line (\d+) in',v[2])})
        rm=set()
        for l in ls:
            j=l-1
            while j>=0 and not re.match(r'proc t(\d+)\(\)',L[j]): j-=1
            if j>=0: rm.add(int(re.match(r'proc t(\d+)',L[j]).group(1)))
        if not rm: print(s,v[2][-300:]); o=[]; break
        o=[x for x in o if int(re.match(r'proc t(\d+)',x).group(1)) not in rm]
        if not o: print('all refused:',s,v[2][:160]); break
    if not o: continue
    x=run([C+'/omg',f]); e=run([T+'/omg','--emit-js',f,f+'.js']); j=run(['node',f+'.js']); tot+=len(o)
    for w,r in (('x64',x),('js',j)):
        if r[:2]!=v[:2]:
            a,b=v[1].split('\n'),r[1].split('\n'); df=[(p,q) for p,q in itertools.zip_longest(a,b) if p!=q]; bad+=1
            print('DIFFERS',repr(s),w,len(df),df[:4],r[2][-200:])
print(tot,'cases',bad,'differ')
