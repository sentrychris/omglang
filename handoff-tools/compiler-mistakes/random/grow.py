"""grow.py SEED: sums that go back to fields, items and variables, with others that hold the same value"""
import random,sys
R=random.Random(int(sys.argv[1])); r=R.randrange; pick=R.choice
ch=lambda p: R.random()<p
print(''';;;omg
alloc rnd := %d
proc r2(n) { rnd := (rnd * 1103515245 + 12345) & 0x7fffffff  return (rnd >> 8) %% n }
class In { alloc text := "in"  alloc list := [0]  alloc raw := to_bytes([9])  alloc num := 1 }
class Out {
    alloc text := "out"
    alloc list := [1, 2]
    alloc raw := to_bytes([1])
    alloc num := 0
    alloc inner := none
    alloc made := 0
    proc init() { self.inner := In() }
    proc addt(s) { self.text := self.text + s  return self.text }
    proc addl(s) { self.list += [s]  return self.list }
    proc addr(s) { self.raw := self.raw + to_bytes([s & 255])  return self.raw }
    proc deep(s) { self.inner.text += s  self.inner.list := self.inner.list + [s]  return self }
    proc given(s) { alloc t := self.text + s  self.text := t  return t }
    proc swap() { alloc t := self.text  self.text := self.inner.text  self.inner.text := t }
}
alloc o := Out()
alloc p := Out()
alloc q := {text: "q", list: [], raw: to_bytes([]), num: 3, inner: {text: "", list: [], raw: to_bytes([]), num: 0}}
alloc ts := ["a", "b", "ccc", ""]
alloc ls := [[], [1], [1, 2]]
alloc bs := [to_bytes([]), to_bytes([1, 2])]
alloc dt := {a: "x", b: "yy", "a key": ""}
alloc dl := {a: [], b: [5]}
alloc keep := []
proc held(v) { append(keep, v)  if length(keep) > 6 { keep := keep[3:] }  return v }
proc sum_of(v) {
    alloc k := type_of(v)
    alloc h := 7
    if k == 4 { alloc b := to_bytes(v)  for x in b { h := (h * 33 + x) & 0xffffffff } return h }
    if k == 5 { for x in v { h := (h * 33 + (type_of(x) == 2 ? x & 0xffff : type_of(x) == 4 ? length(x) : 5)) & 0xffffffff } return h }
    return v
}
proc look(j) {
    alloc out := [j]
    for x in [o, p, q] { for y in [x.text, x.list, x.raw, x.num, x.inner.text, x.inner.list, x.inner.raw] { append(out, [length("" + type_of(y)) + (type_of(y) == 2 ? 0 : length(y)), sum_of(y)]) } }
    for x in [ts, ls, bs, keep] { append(out, [[type_of(y) == 2 ? 0 : length(y), sum_of(y)] for y in x]) }
    for k, v in dt { append(out, [k, length(v), sum_of(v)]) }
    for k, v in dl { append(out, [k, length(v), sum_of(v)]) }
    emit out
}
proc cap() {
    alloc big := 0
    if length(o.text) > 3000 { o.text := o.text[-7:]  big += 1 }
    if length(p.text) > 3000 { p.text := p.text[-7:]  big += 1 }
    if length(q.text) > 3000 { q.text := q.text[-7:] }
    for x in [o, p, q] {
        if length(x.list) > 400 { x.list := x.list[-5:] }
        if length(x.raw) > 3000 { x.raw := x.raw[-5:] }
        if length(x.inner.text) > 3000 { x.inner.text := x.inner.text[:9] }
        if length(x.inner.list) > 400 { x.inner.list := x.inner.list[:3] }
        if length(x.inner.raw) > 3000 { x.inner.raw := x.inner.raw[:3] }
    }
    for i in 0..length(ts) { if length(ts[i]) > 3000 { ts[i] := ts[i][:4] } }
    for i in 0..length(ls) { if length(ls[i]) > 400 { ls[i] := ls[i][:4] } }
    for i in 0..length(bs) { if length(bs[i]) > 3000 { bs[i] := bs[i][:4] } }
    for k in dict_keys(dt) { if length(dt[k]) > 3000 { dt[k] := dt[k][:4] } }
    for k in dict_keys(dl) { if length(dl[k]) > 400 { dl[k] := dl[k][:4] } }
}'''%r(1,2**31))
OW=['o','p','q','o.inner','q.inner','x']
def place(k):   # a place that holds a value of kind t, l or b
    c=r(6)
    f={'t':'text','l':'list','b':'raw'}[k]
    if c<3: return '%s.%s'%(pick(OW),f)
    if k=='t': return pick(['ts[%s]'%pick(['0','1','-1','i % 4','n % length(ts)']),'dt.a','dt["b"]','dt["a key"]','dt[kk]','ts[1.0 > 0.5 ? 1 : 0]'])
    if k=='l': return pick(['ls[%s]'%pick(['0','1','-1','i % 3']),'dl.a','dl["b"]','dl[kk]'])
    return 'bs[%s]'%pick(['0','1','-1','i & 1'])
def val(k,d=2):
    c=r(12 if d else 4)
    if k=='t':
        if c<2: return pick(['"x"','"yz"','"é"','"€uro"','""','"0123456789"*0' if 0 else '"long text that needs room"'])
        if c==2: return 'n' if ch(.5) else '("" + n)'
        if c==3: return 't'
        if c==4: return place('t')
        if c==5: return '(%s + %s)'%(val('t',d-1),val('t',d-1)) if ch(.7) else 'chr(65 + n %% 26)'.replace('%%','%')
        if c==6: return 'o.addt(%s)'%val('t',d-1)
        if c==7: return '%s[:%d]'%(place('t'),r(0,9))
        if c==8: return 'held(%s)'%val('t',d-1)
        if c==9: return '(n %% %d == 0 ? %s : %s)'%(r(2,5),val('t',d-1),val('t',d-1))
        if c==10: return 'p.given(%s)'%val('t',d-1)
        return pick(['f"{n}-"','n % 100','("" + 1.5)'])
    if k=='l':
        if c<2: return pick(['[n]','[]','[n, "a"]','[i, i, i]','[none, true]'])
        if c==2: return 'l'
        if c==3: return '[t]'
        if c==4: return place('l')
        if c==5: return '(%s + %s)'%(val('l',d-1),val('l',d-1))
        if c==6: return 'o.addl(%s)'%pick(['n','t'])
        if c==7: return '%s[%d:]'%(place('l'),r(0,9))
        if c==8: return 'held(%s)'%val('l',d-1)
        if c==9: return '(n %% %d == 0 ? %s : %s)'%(r(2,5),val('l',d-1),val('l',d-1))
        return '[%s, %s]'%(val('t',0),val('t',0))
    if c<3: return pick(['to_bytes([n & 255])','to_bytes([])','to_bytes([1, 2, 3])','bytes_repeat(7, 5)'])
    if c==3: return 'b'
    if c<6: return place('b')
    if c==6: return 'o.addr(n)'
    if c==7: return '%s[%d:]'%(place('b'),r(0,5))
    if c==8: return 'held(%s)'%val('b',d-1)
    return '(n %% %d == 0 ? %s : %s)'%(r(2,5),val('b',d-1),val('b',d-1))
def stmt(ind):
    p='    '*ind; k=pick('tttllb'); c=r(20); a=place(k); e=val(k); v={'t':'t','l':'l','b':'b'}[k]
    if c<4: return p+'%s := %s + %s\n'%(a,a,e)
    if c<7: return p+'%s += %s\n'%(a,e)
    if c==7: return p+'%s := %s + %s\n'%(a,place(k),e)
    if c==8: return p+'%s := %s + %s\n'%(v,a,e)+p+'%s := %s\n'%(a,v)
    if c==9: return p+'%s := %s\n'%(v,a)
    if c==10: return p+'%s := %s\n'%(a,v)
    if c==11: return p+'%s := %s + %s\n'%(v,v,e)
    if c==12: return p+'%s := %s + %s + %s\n'%(a,a,e,val(k,1))
    if c==13: return p+'%s := %s + %s\n'%(a,e,a)
    if c==14: return p+'%s := (n %% %d == 0 ? %s : %s) + %s\n'%(a,r(2,4),a,place(k),e)
    if c==15: return p+'%s := %s + %s\n'%(a,a,a)
    if c==16: return p+pick(['o.swap()\n','o.deep(t)\n','p.deep(n)\n','held(o.text)\n','keep := []\n','held(%s)\n'%a,'x := pick3(n)\n','kk := n & 1 == 0 ? "a" : "b"\n'])
    if c==17: return p+'if n %% %d == 0 {\n'%r(2,6)+stmt(ind+1)+p+'}\n'
    if c==18: return p+'for i in 0..%d {\n'%r(1,5)+stmt(ind+1)+p+'    cap()\n'+p+'}\n'
    return p+pick(['append(keep, %s)\n'%a,'try { %s := %s + none } except e { }\n'%(a,a) if k!='t' else 'n += 1\n','try { %s += [1][5] } except e { }\n'%a,'o.num := o.num + n\n','q.num += 2\n','o.inner.num := o.inner.num + p.inner.num\n'])
print('proc pick3(n) { return n % 3 == 0 ? o : n % 3 == 1 ? p : q }')
for j in range(5):
    clos=ch(.5)
    print('proc w%d(turns) {\n    alloc n := 0\n    alloc i := 0\n    alloc t := "t"\n    alloc l := [3]\n    alloc b := to_bytes([4])\n    alloc x := p\n    alloc kk := "a"'%j)
    if clos: print('    proc more(s) { %sreturn t }'%pick(['t := t + s  ','t += s  ','l := l + [s]  ','l += [s]  t := t + 1  ']))
    print('    loop n < turns {\n        n += 1\n        i := r2(9)')
    print(''.join(stmt(2) for _ in range(r(3,14)))+('        more(%s)\n'%val('t',1) if clos else ''))
    print('        if length(t) > 2000 { t := t[:3] }\n        if length(l) > 300 { l := l[:3] }\n        if length(b) > 2000 { b := b[:3] }')
    print('        cap()\n    }\n    look(%d)\n    emit [t[-20:], length(t), length(l), length(b), sum_of(t), sum_of(l), sum_of(b)]\n}'%j)
for j in range(5):
    for _ in range(r(1,3)): print('try { w%d(%d) } except e { emit [%d, e[0:str_find(e, ":")]] }'%(j,pick([5,40,300]),j))
