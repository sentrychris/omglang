# Does --check complain about an expression that runs well? chk.py TOOLCHAIN DIR
import sys,re,subprocess,glob
from concurrent.futures import ThreadPoolExecutor
T,D=sys.argv[1:3]
def one(f):
    s=open(f).read().split('\n'); c=subprocess.run([T+'/omg','--check',f],capture_output=True,text=True,timeout=100); r=subprocess.run([T+'/omg','--vm',f],capture_output=True,text=True,timeout=100).stdout.split('\n')
    if len(r)<100: return []
    at={}; k=-1
    for i,l in enumerate(s,1):
        m=re.match(r'proc t(\d+)\(\)',l)
        if m: k=int(m.group(1))
        at[i]=k
    out=[]; res={int(l.split(' ')[0])-1:l for l in r if re.match(r'\d+ ',l)}
    for m in re.finditer(r'line (\d+): (.*)',(c.stdout+c.stderr)):
        k=at.get(int(m.group(1)),-1)
        if k<0 or not re.search(r'\d+ \w*Error',res.get(k,'')): out.append('%s:%s %s | %s -> %s'%(f[-9:],m.group(1),m.group(2)[:90],s[int(m.group(1))-1][:80],res.get(k)))
    return out, len(re.findall(r'^File',(c.stdout+c.stderr),re.M))
n=0; tot=0
with ThreadPoolExecutor(3) as p:
    for r in p.map(one,sorted(glob.glob(D+'/p*.omg'))):
        if not r: continue
        tot+=r[1]
        for l in r[0]:
            n+=1
            if n<=25: print(l)
print(n,'wrong of',tot)
