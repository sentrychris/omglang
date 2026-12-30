"""gen.py SEED [STEPS]: a program that runs for long: random operations on lists, texts, dicts, objects,
closures and bytes that stay of bounded size. It says a checksum of everything now and then."""
import random,sys
seed=int(sys.argv[1]); steps=int(sys.argv[2]) if len(sys.argv)>2 else 60000
R=random.Random(seed); r=R.randrange; pick=R.choice
def ch(p): return R.random()<p
LIM=r(20,200)
out=[]
w=out.append
w(";;;omg")
w("alloc rnd := %d"%(r(1,2**31)))
w("proc below(n) { rnd := (rnd * 1103515245 + 12345) & 0x7fffffff  return (rnd >> 8) % n }")
w("""class Node {
    alloc key := 0
    alloc next := none
    alloc bag := []
    alloc tag := ""
    proc init(key) { self.key := key  self.bag := [key]%s }
    proc add(v) { append(self.bag, v)  if length(self.bag) > 12 { self.bag := self.bag[6:] }  return self }
    proc total() { alloc t := self.key  for b in self.bag { if type_of(b) == 2 { t := (t + b) & 0xffffff } }  return t }
}
class Leaf extends Node {
    proc total() { return super.total() ^ %d }
}"""%(pick([""," self.tag := \"n\" + key"]),r(1,9999)))
w("alloc ints := [i * 7 for i in 0..20]")
w("alloc texts := [\"t\" + i for i in 0..10]")
w("alloc table := {}")
w("alloc nodes := [Node(1), Leaf(2)]")
w("alloc raw := to_bytes([1, 2, 3, 4])")
w("alloc nest := [[1], [2, [3]]]")
w("alloc calls := [proc(x) { return x + 1 }]")
w("alloc groups := {}")
w("alloc real := 1.5")
w("alloc errors := 0")
w("alloc mix := [none, true, 1, 2.5, \"s\"]")
# expressions
def I(d=2):
    k=r(14 if d>0 else 4)
    if k==0: return str(r(-50,1000))
    if k==1: return "below(%d)"%r(1,1000)
    if k==2: return "length(%s)"%pick(["ints","texts","raw","nest","nodes","calls","mix"])
    if k==3: return "ints[below(length(ints))]"
    if k==4: return "(%s %s %s)"%(I(d-1),pick(["+","-","^","&","|"]),I(d-1))
    if k==5: return "(%s * %d)"%(I(d-1),r(1,9))
    if k==6: return "(%s %% %d)"%(I(d-1),r(1,99))
    if k==7: return "nodes[below(length(nodes))].total()"
    if k==8: return "length(%s)"%T(d-1)
    if k==9: return "raw[below(length(raw))]"
    if k==10: return "(%s ? %s : %s)"%(B(d-1),I(d-1),I(d-1))
    if k==11: return "ints[%d]"%pick([0,-1])
    if k==12: return "sum_of(%s)"%L(d-1)
    return "calls[below(length(calls))](%s)"%I(d-1)
def T(d=2):
    k=r(11 if d>0 else 3)
    if k==0: return '"%s"'%pick(["","a","xy","é","long text with words","€uro","0"])
    if k==1: return "texts[below(length(texts))]"
    if k==2: return '("k" + below(%d))'%r(1,60)
    if k==3: return "(%s + %s)[:%d]"%(T(d-1),T(d-1),r(1,60))
    if k==4: return 'f"{%s}-{%s}"'%(I(d-1).replace('"','"'),I(0))
    if k==5: return "list_join([%s, %s], \"%s\")"%(T(d-1),T(d-1),pick([",",""," "]))
    if k==6: return "hex(%s & 0xffff)"%I(d-1)
    if k==7: return "nodes[below(length(nodes))].tag"
    if k==8: return "(%s ? %s : %s)"%(B(d-1),T(d-1),T(d-1))
    if k==9: return "cut(%s, %d, %d)"%(T(d-1),r(0,5),r(5,20))
    return "(\"\" + %s)"%I(d-1)
def B(d=1):
    k=r(8 if d>0 else 2)
    if k==0: return "below(%d) < %d"%(r(2,9),r(1,5))
    if k==1: return "length(ints) > %d"%r(1,60)
    if k==2: return "%s < %s"%(I(d-1),I(d-1))
    if k==3: return "%s == %s"%(T(d-1),T(d-1))
    if k==4: return "has_key(table, %s)"%T(d-1)
    if k==5: return "%s in ints"%I(d-1)
    if k==6: return "(%s and %s)"%(B(d-1),B(d-1))
    return "not (%s)"%B(d-1)
def L(d=2):
    k=r(10 if d>0 else 2)
    if k==0: return "ints"
    if k==1: return "[%s]"%", ".join(I(0) for _ in range(r(1,6)))
    if k==2: return "%s[below(5):]"%L(d-1)
    if k==3: return "[(x %s %d) & 0xffff for x in %s if x %% %d != %d]"%(pick("+-*^"),r(1,50),L(d-1),r(2,6),r(0,3))
    if k==4: return "(%s + %s)[:%d]"%(L(d-1),L(d-1),r(5,LIM))
    if k==5: return "%s[::%d]"%(L(d-1),pick([2,3,-1]))
    if k==6: return "[*%s, %s]"%(L(d-1),I(d-1))
    if k==7: return "[length(t) for t in texts]"
    if k==8: return "[b for b in raw]"
    return "groups_of(%s)"%T(0)
def V():
    return pick([I,I,T,L,lambda:"none",lambda:"nodes[below(length(nodes))]",lambda:"%d.%d"%(r(100),r(10)),lambda:"{a: %s, b: %s}"%(I(1),T(1)),lambda:"calls[-1]",lambda:"[%s, [%s]]"%(I(1),T(1)),lambda:"raw",lambda:"mix[below(length(mix))]"])()
n=[0]
def S(d,ind):
    p="    "*ind; n[0]+=1; v="v%d"%n[0]
    k=r(30 if d>0 else 24)
    if k==0: return [p+"append(ints, (%s) & 0xffffff)"%I()]
    if k==1: return [p+"append(texts, %s)"%T()]
    if k==2: return [p+"table[%s] := %s"%(T(1),V())]
    if k==3: return [p+"if length(ints) > 3 { list_pop(ints%s) }"%pick([""])]
    if k==4: return [p+"ints[below(length(ints))] %s (%s) & 0xffffff"%(pick([":="]),I())]
    if k==5: return [p+"nodes[below(length(nodes))].add(%s)"%V()]
    if k==6: return [p+"nodes[below(length(nodes))].next := nodes[below(length(nodes))]"]
    if k==7: return [p+"append(nodes, %s(%s))"%(pick(["Node","Leaf"]),I(1))]
    if k==8: return [p+"raw := to_bytes([%s & 255, %s & 255, *raw[:%d]])"%(I(1),I(1),r(1,60))]
    if k==9: return [p+"raw[below(length(raw))] := (%s) & 255"%I(1)]
    if k==10: return [p+"nest := [%s, nest[:%d]]"%(V(),r(1,3)), p+"if below(%d) == 0 { nest := [%s] }"%(r(5,30),V())]
    if k==11:
        return [p+"alloc %s := %s"%(v,I(1)), p+"append(calls, proc(x) { %s := (%s + x) & 0xfff  return %s })"%(v,v,v)]
    if k==12: return [p+"alloc %s := %s"%(v,V()), p+"append(calls, proc(x) { return type_of(%s) + x %% %d })"%(v,r(1,99))]
    if k==13:
        g=T(1); return [p+"alloc %s := %s"%(v,g), p+"if not has_key(groups, %s) { groups[%s] := [] }"%(v,v), p+"append(groups[%s], (%s) & 0xffff)"%(v,I(1))]
    if k==14: return [p+"real := real * %s + %s"%(pick(["0.5","0.25","-0.75"]),pick(["1.0","below(9)","length(ints)"]))]
    if k==15: return [p+"mix[below(length(mix))] := %s"%V()]
    if k==16: return [p+"for key in dict_keys(table)[:%d] { dict_delete(table, key) }"%r(1,9)]
    if k==17: return [p+"alloc [a%s, b%s] := [%s, %s]"%(v,v,V(),I(1)), p+"mix := [a%s, *mix[:%d]]"%(v,r(2,20)), p+"append(ints, b%s & 0xffff)"%v]
    if k==18: return [p+"try { %s } except e { errors += 1  append(texts, e[:%d]) }"%(pick(["ints[length(ints)] := 1","panic(%s)"%T(1),"emit none + 1","mix[0]()","raise(\"OwnError\", %s)"%T(1),"alloc q := {a: 1}.b","alloc q := int(%s)"%T(1)]),r(1,40))]
    if k==19: return [p+"texts[below(length(texts))] := %s"%T()]
    if k==20: return [p+"ints := %s"%L(), p+"if length(ints) == 0 { ints := [1] }"]
    if k==21: return [p+"append(ints, deep(nest, 0) & 0xffff)"]
    if k==22: return [p+"mix := [*mix, %s][-%d:]"%(V(),r(2,30))]
    if k==23: return [p+"alloc %s := {**table, z: %s}"%(v,I(1)), p+"if length(dict_keys(%s)) < %d { table := %s }"%(v,r(10,50),v)]
    if k==24: return [p+"for i in 0..%d {"%r(1,8)]+S(d-1,ind+1)+[p+"}"]
    if k==25: return [p+"if %s {"%B()]+S(d-1,ind+1)+[p+"} else {"]+S(d-1,ind+1)+[p+"}"]
    if k==26: return [p+"for t%s in texts[:%d] {"%(v,r(1,6))]+S(d-1,ind+1)+[p+"    if length(t%s) > %d { break }"%(v,r(1,9)),p+"}"]
    if k==27: return [p+"try {"]+S(d-1,ind+1)+[p+"} finally {"]+S(d-1,ind+1)+[p+"}"]
    if k==28: return [p+"alloc %s := %s"%(v,V()),p+"match type_of(%s) {"%v,p+"    case 2 { append(ints, %s & 0xff) }"%v,p+"    case 4, 5 { append(ints, length(%s)) }"%v,p+"    else { append(mix, %s) }"%v,p+"}"]
    return [p+"alloc %s := 0"%v,p+"loop %s < %d {"%(v,r(1,6)),p+"    %s += 1"%v]+S(d-1,ind+1)+[p+"}"]
w("proc sum_of(xs) { alloc t := 0  for x in xs { t := (t + x) & 0xffffff }  return t }")
w("proc cut(t, a, b) { return t[a:b] }")
w("proc groups_of(k) { return has_key(groups, k) ? groups[k] : [below(9)] }")
w("proc deep(v, n) { if n > 40 or type_of(v) != 5 { return type_of(v) }  alloc t := 1  for x in v { t := (t * 3 + deep(x, n + 1)) & 0xffffff }  return t }")
ops=r(6,14)
for o in range(ops):
    w("proc op%d() {"%o)
    for _ in range(r(1,4)):
        for l in S(2,1): w(l)
    w("}")
w("proc bound() {")
w("    if length(ints) > %d { ints := ints[length(ints) - %d:] }"%(LIM,LIM//2+1))
w("    if length(texts) > %d { list_truncate(texts, %d) }"%(LIM,LIM//3+1))
w("    if length(nodes) > %d { nodes := nodes[%d:] }"%(LIM//2+4,LIM//4+1))
w("    if length(calls) > %d { calls := calls[length(calls) - %d:] }"%(LIM//2+4,LIM//4+1))
w("    if length(dict_keys(table)) > %d { table := {} }"%LIM)
w("    if length(dict_keys(groups)) > %d { groups := {} }"%(LIM//2))
w("    for k in dict_keys(groups) { if length(groups[k]) > %d { groups[k] := groups[k][%d:] } }"%(LIM//2+4,LIM//4+1))
w("    if length(mix) > %d { mix := mix[:%d] }"%(LIM,LIM//2+1))
w("}")
w("""proc check(i) {
    alloc t := 0
    for x in texts { for b in string_bytes(x) { t := (t * 31 + b) & 0xffffffff } }
    for n in nodes { t := (t * 7 + n.total()) & 0xffffffff }
    for k in dict_keys(table) { t := (t * 5 + length(k) + type_of(table[k])) & 0xffffffff }
    for k in dict_keys(groups) { t := (t * 3 + sum_of(groups[k])) & 0xffffffff }
    for b in raw { t := (t * 11 + b) & 0xffffffff }
    for m in mix { t := (t * 13 + deep(m, 0)) & 0xffffffff }
    emit f"{i} {length(ints)} {sum_of(ints)} {length(texts)} {t} {errors} {length(calls)} {float_bits("" + real)}"
}""")
w("alloc steps := length(args) > 1 ? int(args[1]) : %d"%steps)
w("for i in 0..steps {")
w("    match below(%d) {"%ops)
for o in range(ops): w("        case %d { %s }"%(o,"try { op%d() } except e { errors += 1  append(texts, e[:20]) }"%o if ch(.7) else "op%d()"%o))
w("    }")
w("    if i %% %d == 0 { bound() }"%r(5,60))
w("    if i % (steps // 10) == 0 { check(i) }")
w("}")
w("check(steps)")
print("\n".join(out))
