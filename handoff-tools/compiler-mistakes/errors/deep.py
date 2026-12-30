# nested calls that keep k values waiting while the innermost fails, for depths around 64
import subprocess
from concurrent.futures import ThreadPoolExecutor
def prog(k):
    s=';;;omg\nproc bad(x) { return [x][5] }\nproc two(a, b) { return a }\nproc f(p) {\n    alloc q := [p]\n    return '
    s+=''.join('two([%d], '%i for i in range(k-1))+'bad(q)'+')'*(k-1)+'\n}\n'
    s+='alloc n := 0\nfor i in 0..int(args[-1]) { try { f([i]) } except e: IndexError { n += 1 } }\nemit n\n'
    return s
def run(k):
    b=f'/tmp/w/lk/deep_{k}'; open(b+'.omg','w').write(prog(k))
    a=subprocess.run(['/tmp/tc5/omg','--emit-c',b+'.omg',b+'.c'],capture_output=True,text=True)
    if a.returncode: return k,a.stderr[:200]
    subprocess.run(['cc','-O1','-w','-o',b,b+'.c','-lm','-ldl'],check=True)
    r=[]
    for n in (2000,20000):
        x=subprocess.run([b,str(n)],capture_output=True,text=True,env={'LD_PRELOAD':'/tmp/w/lk/mi2.so'}); r.append((x.stdout.strip(),x.stderr.strip()[-60:]))
    return k,r,open(b+'.c').read().count('omg_row[')
with ThreadPoolExecutor(4) as ex:
    for r in ex.map(run,[2,30,31,32,33,60,61,62,63,64,65,66,70]): print(r)
