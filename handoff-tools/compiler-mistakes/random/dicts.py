"""dicts.py SEED: dicts written out in every size, and dicts and lists that grow and shrink past the sizes where their
storage changes; a second program in the same file (sorted lists of numbers) says what they should hold"""
import random,sys
R=random.Random(int(sys.argv[1])); r=R.randrange; pick=R.choice
ch=lambda p: R.random()<p
o=[]
w=o.append
w(''';;;omg
alloc rnd := %d
proc r2(n) { rnd := (rnd * 1103515245 + 12345) & 0x7fffffff  return (rnd >> 8) %% n }
proc h(x, v) { return (x * 33 + v) & 0xffffffff }
proc sum_d(d) {
    alloc x := length(d)
    for k, v in d { x := h(x, length(k))  x := h(x, type_of(v) == 2 ? v & 0xffff : type_of(v) >= 4 and type_of(v) <= 6 ? length(v) : 3) }
    return x
}'''%r(1,2**31))
names=['a','b','key','x1','long_name_of_a_key','é','two words','k','n','v','text','left','right','up']
def lit(n,d=0):
    ks=[]
    for i in range(n):
        k=pick(names)+(str(r(0,60)) if ch(.8) else '')
        if ch(.03) and ks: k=pick(ks)
        ks.append(k)
    it=[]
    for k in ks:
        q=k if k.replace('_','a').isalnum() and k.isascii() else '"%s"'%k
        c=r(12)
        v=pick(['n','i','1','2.5','"text"','none','true','"" + n','xs','[n]','"a" + i','n * 2','-1','big'])
        if c==0 and d<2: v=lit(r(0,9),d+1)
        if c==1: v='[%s, %s]'%(v,v)
        if c==2: v='f(n)'
        it.append(q+': '+v)
    if ch(.06): it.insert(r(len(it)+1),'**small')
    return '{'+', '.join(it)+'}'
w('proc f(x) { return x % 7 == 0 ? none : x }')
for j in range(8):
    n=pick([0,1,2,3,4,5,6,7,8,9,10,11,12,13,15,16,17,20,31,32,33,40,64,65,100,128,130]); 
    w('proc lit%d(turns) {\n    alloc x := %d\n    alloc xs := ["q", 1]\n    alloc big := 1 << 40\n    alloc small := {a: 1, zz: 2}\n    alloc old := {}\n    for n in 0..turns {\n        alloc i := n & 3\n        alloc d := %s'%(j,r(99),lit(n)))
    for _ in range(r(1,7)):
        w('        try { '+pick(['d.a := n','d.key := "" + n','dict_delete(d, "%s%d")'%(pick(['a','b','k']),r(60)),'d["new" + n] := n','for k in 0..%d { d["m" + k] := k }'%r(1,40),
          'alloc e := {**d, a: 5}\n        x := h(x, sum_d(e))','if n %% %d == 0 { old := d }'%r(1,9),'old["o" + n] := 1  if length(old) > 90 { old := {} }','for k in dict_keys(d) { if r2(3) == 0 { dict_delete(d, k) } }',
          'x := h(x, has_key(d, "%s") ? 1 : 0)'%pick(names),'xs := [length(d), n]','if n % 5 == 0 { d := freeze(d) }','small := {a: length(d), zz: n}' if ch(.3) else 'small := {zz: n, b%d: 1}'%r(30),'try { d.a := h(1, n) } except e { x := h(x, 1) }','d.x1 := (has_key(d, "x1") and type_of(d.x1) == 2 ? d.x1 : 0) + 1'])+' } except zz { x := h(x, 7) }')
    w('        x := h(x, sum_d(d))\n        x := h(x, sum_d(old))\n    }\n    return [x, old]\n}\ntry { emit lit%d(%d) } except e { emit e[0:str_find(e, ":")] }'%(j,pick([3,50,400])))
# dicts that grow and shrink around the sizes, beside a model of lists
edge=pick([8,16,85,128,170,171,192,255,256,257,341,512,1000,4096,21845,30000,32768,43690,49152,65535,65536,65537,70000,87381,100000])
w('''
proc key_of(n) { return %s }
proc walk(edge, turns) {
    alloc d := %s
    alloc there := bytes_repeat(0, edge * 2 + 100)      # is key n there?
    alloc val := list_repeat(0, edge * 2 + 100)
    alloc many := 0
    alloc x := 1
    alloc next := 0
    proc put(n, v) { if there[n] == 0 { there[n] := 1  many += 1 }  val[n] := v  d[key_of(n)] := v }
    proc cut(n) { alloc was := dict_delete(d, key_of(n))  if was != (there[n] == 1) { emit ["delete", n, was] }  if was { many -= 1 }  there[n] := 0 }
    for n in 0..edge - %d { put(n, n) }
    for t in 0..turns {
        alloc up := r2(3) != 0
        for _ in 0..r2(%d) {
            alloc n := r2(edge * 2 + 100)
            if up { put(n, t) } else { cut(n) }
        }
        if length(d) != many { emit ["length", length(d), many] break }
        for _ in 0..60 {
            alloc n := r2(edge * 2 + 100)
            if has_key(d, key_of(n)) != (there[n] == 1) { emit ["there", t, n] return x }
            if there[n] == 1 and d[key_of(n)] != val[n] { emit ["value", t, n, d[key_of(n)], val[n]] return x }
        }
        if t %% %d == 0 {
            alloc seen := 0
            for k, v in d { seen += 1  x := h(x, v) }
            if seen != many { emit ["seen", seen, many] }
        }
        if t %% %d == 5 { alloc c := {**d}  c["other"] := 1  if length(c) != many + 1 { emit ["copy", length(c), many] }  if r2(2) == 0 { dict_delete(c, "other")  d := c } }
    }
    for n in 0..length(there) { if there[n] != (has_key(d, key_of(n)) ? 1 : 0) or there[n] == 1 and d[key_of(n)] != val[n] { emit ["end", n] } }
    if r2(2) == 0 { for n in 0..length(there) { if there[n] == 1 { cut(n) } }  emit [length(d), d]  for n in 0..200 { put(n, n) }  x := h(x, sum_d(d)) }
    return x
}
emit walk(%d, %d)'''%(pick(['"k" + n','"" + n','n','"key number " + n + " of many"','n * 65536','n * 1000003']),pick(['{}','{}','{a: 0, b: 1}' if 0 else '{}']),r(0,8),pick([3,20,max(4,edge//3)]),pick([10,37]),pick([11,50,1000]),edge,pick([30,200]) if edge>5000 else 400))
# lists, bytes and texts above a mebibyte
size=pick([100,4000,32000,65000,65536,66000,131072,150000,262144,400000])
w('''
proc large(size, turns) {
    alloc xs := %s
    alloc bs := bytes_repeat(3, size * %d)
    alloc t := %s
    alloc lists := [xs, [], [1]]
    alloc x := 5
    alloc obj := {list: [], raw: to_bytes([]), text: ""}
    alloc sum := 0
    for v in xs { sum := h(sum, v) }
    x := h(x, sum)
    for n in 0..turns {
'''%(pick(['[i for i in 0..size]','list_repeat(7, size)','list_repeat(1, 5)']),pick([1,8,16,17]),pick(['"ab"','list_join(["" + i for i in 0..size], "")'])))
for _ in range(r(4,12)):
    a=pick(['xs','lists[%d]'%r(3),'obj.list']); b=pick(['bs','obj.raw']); k=r(16)
    w('        '+[
      'for i in 0..%d { append(%s, i) }'%(pick([10,1000,40000]),a),
      'for i in 0..min(length(%s), %d) { x := h(x, list_pop(%s)) }'%(a,pick([5,3000,50000]),a),
      '%s := %s + [n, n + 1]'%(a,a),
      '%s += [n]'%a,
      '%s := %s[length(%s) // 3:]'%(a,a,a),
      '%s := %s + %s[:%d]'%(a,a,pick(['xs','lists[0]','obj.list']),pick([10,20000])),
      'list_truncate(%s, length(%s) - length(%s) // %d)'%(a,a,a,r(2,9)),
      '%s := to_bytes([1, 2]) + %s'%(b,b),
      '%s += bytes_repeat(n & 255, %d)'%(b,pick([1,5000,300000])),
      'for i in 0..%d { append(%s, i & 255) }'%(pick([10,5000,70000]),b),
      'list_truncate(%s, length(%s) - length(%s) // %d)'%(b,b,b,r(2,9)),
      't += "" + n','t := t + t[:%d]'%pick([5,100000]),'obj.text := obj.text + t[:%d]'%pick([5,100000]),
      'lists[%d] := %s'%(r(3),pick(['xs','obj.list','[*xs, 1]'])),
      'if length(%s) > 9 { %s[length(%s) - 3] := n  list_pop(%s, %d) }'%(a,a,a,a,pick([0,3,-2])),
    ][k])
w('''        for l in [xs, lists[0], lists[1], lists[2], obj.list] { alloc many := length(l)  x := h(x, many)  if many > 3 { x := h(x, l[many - 1] + l[many // 2] + l[r2(many)]) } }
        for l in [bs, obj.raw] { alloc many := length(l)  x := h(x, many)  if many > 3 { x := h(x, l[many - 1] + l[many // 2] + l[r2(many)]) } }
        x := h(x, length(t) + length(obj.text))
        if length(xs) > 600000 { xs := xs[:5] }
        for i in 0..3 { if length(lists[i]) > 600000 { lists[i] := lists[i][-9:] } }
        if length(obj.list) > 600000 { obj.list := [] }
        if length(bs) > 9000000 { bs := bs[:70000] }
        if length(obj.raw) > 9000000 { obj.raw := obj.raw[1:9] }
        if length(t) > 3000000 { t := t[-1000:] }
        if length(obj.text) > 3000000 { obj.text := "" }
    }
    for l in [xs, lists[0], lists[1], lists[2], obj.list] { for v in l { x := h(x, v) } }
    for v in bs { x := (x ^ v) * 5 & 0xffffffff }
    for v in obj.raw { x := (x ^ v) * 5 & 0xffffffff }
    return [x, t[-30:], obj.text[-30:]]
}
try { emit large(%d, %d) } except e { emit e[0:str_find(e, ":")] }'''%(size,pick([20,60])))
print('\n'.join(o))
