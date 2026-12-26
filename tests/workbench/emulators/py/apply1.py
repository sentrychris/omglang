import re
P='/home/user/omglang/tools/gb/gba_core.omg'; s=open(P).read()
exec(open('/tmp/w/py/newcpu.py').read().replace('\nwith open','\n#').split("\nL = []")[0])
def rep(a,b,n=1):
    global s
    c=s.count(a); assert c==n,(c,a[:200]); s=s.replace(a,b)
new=open('/tmp/w/newcpu.omg').read()
i=s.index("# Runs until `cpu_cyc` reaches run_limit()."); j=s.index("# === Event-Driven Scheduler")
s=s[:i]+new+"\n"+s[j:]
# registers
k=s.index("# Runs until `cpu_cyc` reaches run_limit()."); e=s.index("# === Event-Driven Scheduler")
def conv(t):
    out=[]; pos=0
    for m in re.finditer(r'(?<![\w.])reg\[',t):
        if m.start()<pos: continue
        d=0; q=m.end()-1
        while True:
            if t[q]=='[': d+=1
            if t[q]==']':
                d-=1
                if d==0: break
            q+=1
        idx=conv(t[m.end():q])
        rest=t[q+1:]
        mm=re.match(r' := ([^\n]*)',rest)
        out.append(t[pos:m.start()])
        if mm:
            val=mm[1]
            for stop in (' }',' #'):
                if stop in val: val=val[:val.index(stop)]
            val=val.rstrip()
            assert ' := ' not in val, val
            out.append('reg_set(%s, %s)'%(idx,conv(val)))
            pos=q+1+len(' := ')+len(val)
        else:
            out.append('reg_get(%s)'%idx); pos=q+1
    out.append(t[pos:]); return ''.join(out)
s=conv(s[:k])+s[k:e]+conv(s[e:])
rep("alloc reg := list_repeat(0, 32)         # r0..r15; 16 and 17: see \"Decoded Code\"\n",
"# r0..r15, four bytes each, lowest first. 16 to 18: see \"Decoded Code\".\nalloc regs := bytes_repeat(0, 128)\n\nproc reg_get(n) {\n    alloc a := n << 2\n    return "+rd4('regs','a')+"\n}\n\nproc reg_set(n, v) {\n    alloc a := n << 2\n    "+wr4('regs','a','v')+"\n}\n\n")
open(P,'w').write(s)
