# resolves conflicts in the list of kernel parts: ours plus what theirs added to the base
import re,subprocess,sys
p='tools/os/build_os.omg'; s=open(p).read()
m=re.search(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',s,flags=re.S)
base=subprocess.run(['git','show',':1:'+p],capture_output=True,text=True).stdout
L=lambda t:re.findall(r'"([^"]+)"',re.search(r'DEFAULT_KERNEL_PARTS := \[(.*?)\]',t).group(1))
o,t,b=L(m.group(1)),L(m.group(2)),L(base)
for i,x in enumerate(t):
    if x not in b and x not in o:
        prev=t[i-1]; o.insert(o.index(prev)+1,x); print('added',x,'after',prev)
line='alloc DEFAULT_KERNEL_PARTS := ['+', '.join('"%s"'%x for x in o)+']\n'
s=s[:m.start()]+line+s[m.end():]
assert '<<<<' not in s
open(p,'w').write(s)
