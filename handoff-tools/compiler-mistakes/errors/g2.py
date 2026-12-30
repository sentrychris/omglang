# which statements that fail inside a try keep something: each makes a fresh big list, fails, forgets it
import subprocess,re,sys
from concurrent.futures import ThreadPoolExecutor
G='alloc g := []\nalloc d := {}\nalloc s := ""\nproc big() { return [i for i in 0..40] }\n'
C={}
def add(n,setup,st): C[n]=(setup,st)
for scope in ('glob','loc'):
    v={'glob':('g','d'),'loc':('a','b')}[scope]; x,y=v
    for n,st in {
     'store_range':f'{x}[length({x})] := 1','store_kind':f'{x}["a"] := 1','load_range':f'emit {x}[99]','load_kind':f'emit {x}["q"]','append_kind':f'append({y}, {x})',
     'add':f'emit {x} + 1','add2':f'emit 1 + {x}','mul':f'emit {x} * 2','cmp':f'emit {x} < 2','cmp2':f'emit {x} < {y}','neg':f'emit -{x}','dot':f'emit {x}.foo','dictkey':f'emit {y}.nokey','dictidx':f'emit {y}["nokey"]','call':f'{x}(1)','calld':f'{y}(1)','callargs':f'three(1, {x}, {y})()','slice':f'emit {x}["a":]','slicestep':f'emit {x}[::0]','for':f'for q in 5 {{ emit {x} }}','destr':f'alloc [m, n] := {x}','destr2':f'alloc [m, [n, o]] := [{x}, {x}]','spread':f'emit [*{x}, *5]','spreadd':f'emit {{**{y}, **5}}','in':f'emit 1 in 5','in2':f'emit {x} in "s"','aug':f'{x}[99] += 1','aug2':f'{x}[0] += "x" - 1','aug3':f'{y}.nokey += 1','raise':f'raise("K", {x})','panic':f'panic({x})','pop':f'list_pop({x}, 99)','trunc':f'list_truncate({x}, "a")','rep':f'list_repeat({x}, "a")','join':f'list_join({x}, ",")','keys':f'dict_keys({x})','del':f'dict_delete({x}, "a")','has':f'has_key({x}, "a")','int':f'int({x})','freeze':f'alloc fz := freeze({x})  fz[0] := 1','freezed':f'alloc fz := freeze({y})  fz.q := {x}','args':f'three({x}, {x}, bad({x}))','listlit':f'emit [{x}, {y}, bad({x})]','dictlit':f'emit {{p: {x}, q: bad({x})}}','fstr':f'emit f"{{length({x})}}{{bad({x})}}"','comp':f'emit [bad({x}) for q in {x}]','comp2':f'emit [q for q in {x} if bad(q)]','compd':f'emit {{"" + q: bad({x}) for q in {x}}}','tern':f'emit bad({x}) ? {x} : {y}','andor':f'emit {x} == {x} and bad({y})','store_attr':f'{x}.foo := {y}','store_bad':f'{x}[0] := bad({x})','store_bad2':f'{x}[bad({y})] := {x}','store_dbad':f'{y}[{x}] := {x}','slicebad':f'emit {x}[bad(1):]','method':f'o.nomethod({x})','methodbad':f'o.m({x}, bad({x}))','new':f'K({x}, {x}, {x})','newbad':f'K(bad({x}))','closure':f'alloc cl := proc(z) {{ return bad({x}) }} cl({x})','nestedcall':f'deeper({x}, {y})','facts':f'facts {x} == 1','format':f'emit f"{{{x}:.2f}}"','bytes':f'to_bytes({x} + ["s"])','bts':f'bytes_to_string({x} + ["s"])','strfind':f'str_find("a", {x})','callb':f'call_builtin("length", {x}, {x})','typed':f'typed({x})','typedres':f'typedres({x})','matchbad':f'match {x} {{ case bad({x}) {{ }} }}','finally':f'try {{ bad({x}) }} finally {{ {x} := {x}[1:] }}','reraise':f'try {{ bad({x}) }} except e2 {{ raise() }}','reraise2':f'try {{ bad({x}) }} except e2 {{ emit {x} + 1 }}','loopbad':f'for q in {x} {{ for r in {x} {{ bad({x}) }} }}','loopd':f'for q in dict_keys({y}) {{ bad(q) }}','forpair':f'for [q, r] in {x} {{ }}','abs':f'abs({x})','floor':f'floor({x})','chr':f'chr({x})','ascii':f'ascii({x})','hex':f'hex({x})','frm':f'alloc t2 := {x}[0:2] t2[5] := 1','super':f'K2({x}).m({x}, 1)','is':f'emit {x} is 5','div':f'emit {x}[0] / 0','mod':f'emit {x}[1] % 0','shift':f'emit {x}[1] << 99'}.items(): add(n+'_'+scope,(x,y),st)
D='proc three(a, b, c) { return a }\nproc bad(x) { panic("bad") }\nproc deeper(x, y) { alloc z := [x, y]  for q in z { bad(z) }  return z }\nproc typed(x: Int) { return x }\nproc typedres(x): Int { return x }\nclass K { alloc v := 1  proc init(a) { self.v := a }  proc m(a, b) { return bad(a) } }\nclass K2 extends K { proc m(a, b) { return super.m(a, b) } }\nalloc o := K(1)\n'
way=sys.argv[1]
def run(n):
    (x,y),st=C[n]
    if n.endswith('glob'): body=f'proc one() {{ g := big()  d := {{list: big(), n: 1}}  try {{ {st} }} except e {{ last := e }} }}\n'
    else: body=f'proc one() {{ alloc a := big()  alloc b := {{list: big(), n: 1}}  try {{ {st} }} except e {{ last := e }} }}\n'
    src=';;;omg\n'+G+'alloc last := ""\n'+D+body+'for i in 0..60000 { one() }\nif args[-1] == "show" { emit last }\n'
    f='/tmp/w/lk/g_'+way+'_'+n; open(f+'.omg','w').write(src)
    if way=='c':
        a=subprocess.run(['/tmp/tc6/omg','--emit-c',f+'.omg',f+'.c'],capture_output=True,text=True)
        if a.returncode: return n,'compile '+(a.stderr+a.stdout)[:150]
        subprocess.run(['cc','-O0','-w','-o',f,f+'.c','-lm','-ldl']); c=[f]
    elif way=='vm': c=['/tmp/tc6/omg','--vm',f+'.omg']
    else: c=['/tmp/tc6/omg',f+'.omg']
    import os
    e=dict(os.environ); 
    if way=='c': e['LD_PRELOAD']='/tmp/w/lk/mi.so'
    r=subprocess.run(['timeout','60']+c,capture_output=True,text=True,errors='replace',stdin=subprocess.DEVNULL,env=e)
    for q in (f,f+'.c'):
        if os.path.exists(q): os.remove(q)
    m=re.search(r'in use (\d+) KB',r.stderr)
    return n,int(m.group(1)) if m and r.returncode==0 else (r.returncode,r.stderr[-200:])
only=sys.argv[2:] or list(C)
if __name__=='__main__':
  with ThreadPoolExecutor(4) as ex:
    for n,m in ex.map(run,only):
        if not isinstance(m,int) or m>400: print(n,m,C[n][1],flush=True)
  print('done',len(only))
