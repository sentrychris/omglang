G='/tmp/w/py/newcpu.py'; t=open(G).read()
def rep(a,b,n=1):
    global t
    c=t.count(a); assert c==n,(c,a[:300]); t=t.replace(a,b)
rep("alloc here := enter_wait\n","alloc here := enter_wait & 0xF0\n")
rep("here := enter_wait\n            if at","here := enter_wait & 0xF0\n            if at")
rep("alloc shift := enter_shift\n","alloc shift := enter_shift & 3\n")
rep("shift := enter_shift\n            here","shift := enter_shift & 3\n            here")
rep(" < rom_len and"," < length(rom) and")
rep('if c} {{ next := 2 }} else' if False else 'f"if {c} {{ next := 2 }} else {{ left -= (w >> 16) & 31 next := 1 }}"','f"if {c} {{ left += 1 next := 2 }} else {{ left -= (w >> 16) & 31 next := 1 }}"')
t=t.replace('\\nnext := 3"','\\nleft += 1\\nnext := 3"')
i=t.index("I = f"); 
open(G,'w').write(t)
P='/home/user/omglang/tools/gb/gba_core.omg'; s=open(P).read()
def rep(a,b,n=1):
    global s
    c=s.count(a); assert c==n,(c,a[:200]); s=s.replace(a,b)
rep("alloc tm_data := list_repeat(0, 1024)","alloc tm_data := bytes_repeat(0, 1024)")
rep("alloc tm_idle := list_repeat(0, 256) ","alloc tm_idle := bytes_repeat(0, 256)")
rep('''    # Costs nothing when the operation behind it runs, which has the whole cost.
    code_put(1, at, w)
    return enc(OP_IF + cond, 0, f, 0, 0, 0)
''','''    # The operation behind it has the whole cost, so this one gives its cycle back
    # when that runs.
    code_put(1, at, w)
    return enc(OP_IF + cond, 1, f - 1, 0, 0, 0)
''')
for o in ("OP_POST, 0, rn","OP_PRE, 0, rn","OP_INDEX, 0, 0","OP_POST_INDEX, 0, rn","OP_PRE_INDEX, 0, rn"): rep("enc("+o,"enc("+o.replace(" 0,"," 1,",1))
open(P,'w').write(s)
