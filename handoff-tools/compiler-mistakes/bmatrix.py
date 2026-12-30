import importlib.util,sys
sys.argv=['x','none0']
src=open('/tmp/w/matrix.py').read().split('m=sys.argv[1]')[0]
exec(src)
V1=VALS
V2=['none','true','0','1','-1','2','3','8','64','255','256','-256','9223372036854775807','(-9223372036854775807 - 1)','0.0','0.5','2.0','-1.5','1e300','(1e400 - 1e400)','1e400','""','"a"','"5"','"é"','"aé€😀b"','"\\0"','[]','[1]','["a", "b"]','[1, 300]','bytes_repeat(0, 0)','to_bytes([1, 2, 3])','{}','{a: 1}','freeze({a: 1})','fun','K','k']
V3=['none','0','1','-1','2','5','9223372036854775807','(-9223372036854775807 - 1)','1.0','""','"b"','[]','to_bytes([1, 2, 3])','[1, 2, 3]','["a", "é"]','"aéb"','{a: 1}']
one=['length','chr','ascii','string_bytes','bytes_to_string','int','float','hex','binary','float_bits','bits_to_float','type_of','abs','floor','ceil','round','sqrt','log','sin','cos','tan','list_pop','to_bytes','value_to_bytes','bytes_to_value','dict_keys','freeze','list_join','append','bytes_shared']
two=['str_find','binary','pow','append','list_pop','list_truncate','list_join','list_repeat','bytes_repeat','has_key','dict_delete','value_to_bytes','call_builtin','bytes_to_value']
three=['str_find']
p=[HEAD,'proc v1() { return ['+', '.join(V1)+'] }','proc v2() { return ['+', '.join(V2)+'] }','proc v3() { return ['+', '.join(V3)+'] }']
p.append('''
proc sh(v) { if type_of(v) == 5 and length(v) > 50 { return "long" + length(v) } if type_of(v) == 3 { return f"{v:.9}" } return show(v) }
''')
for r in ('sin','cos','tan','log','sqrt'): pass
def body(name, args, sets):
    s=f'proc t_{name}_{len(args)}() {{\n'
    ind=''
    for i,(a,vs) in enumerate(zip(args,sets)): s+=f'for i{i}, {a} in {vs}() {{\n'
    # fresh values each time since mutated
    for i,(a,vs) in enumerate(zip(args,sets)): s+=f'  alloc y{i} := {vs}()[i{i}]\n'
    call=f'{name}('+', '.join(f'y{i}' for i in range(len(args)))+')'
    guard=''
    if name in('list_repeat','bytes_repeat'): guard='if (type_of(y1) == 2 and y1 > 1000) { continue }\n'
    if name=='bytes_shared': guard='if (type_of(y0) == 2 and y0 > 1000) { continue }\n'
    s+=guard
    s+='  alloc r := ""\n  try { r := sh('+call+') } except e { r := kind(e) }\n'
    s+=f'  emit "{name} " + '+' + "," + '.join(f'i{i}' for i in range(len(args)))+' + " " + r + " " + sh(y0)\n'
    s+='}\n'*len(args)+'}\n'+f't_{name}_{len(args)}()'
    return s
for n in one: p.append(body(n,['a'],['v1']))
for n in two: p.append(body(n,['a','b'],['v2','v2']))
for n in three: p.append(body(n,['a','b','c'],['v3','v3','v3']))
p.append('''proc sl() { for i, x in v3() { for j, a in v3() { for l, b in v3() { for m, c in v3() {
 alloc y := v3()[i] alloc r := ""
 try { r := sh(y[a:b]) } except e { r := kind(e) } emit "sl " + i + "," + j + "," + l + " " + r
 try { r := sh(y[a:b:c]) } except e { r := kind(e) } emit "st " + i + "," + j + "," + l + "," + m + " " + r
 try { r := "ok" y[a] := b } except e { r := kind(e) } emit "set " + i + "," + j + "," + l + " " + r + " " + sh(y)
 try { r := "ok" y[a] += b } except e { r := kind(e) } emit "aug " + i + "," + j + "," + l + " " + r + " " + sh(y)
}}}}
for i, x in v2() { for j, a in v2() { alloc r := "" try { r := sh(x[a]) } except e { r := kind(e) } emit "ix " + i + "," + j + " " + r }}
for i, x in v2() { alloc r := "" 
 try { r := sh(x.a) } except e { r := kind(e) } emit "at " + i + " " + r 
 try { alloc n := [] for q in x { append(n, q) } r := sh(n) } except e { r := kind(e) } emit "for " + i + " " + r 
 try { alloc n := [] for q, w in x { append(n, q) append(n, w) } r := sh(n) } except e { r := kind(e) } emit "for2 " + i + " " + r 
 try { alloc [n, m] := x r := sh(n) + sh(m) } except e { r := kind(e) } emit "des " + i + " " + r 
 try { r := sh([*x]) } except e { r := kind(e) } emit "spr " + i + " " + r 
 try { r := sh({**x}) } except e { r := kind(e) } emit "dsp " + i + " " + r 
 try { r := x(1) r := sh(r) } except e { r := kind(e) } emit "call " + i + " " + r 
 try { r := sh(x.a(1)) } except e { r := kind(e) } emit "mcall " + i + " " + r 
 for j, y in v2() { try { r := sh([z for z in x..y][0:3]) } except e { r := kind(e) } if type_of(x) != 2 or type_of(y) != 2 or abs(y / 2 - x / 2) < 1000 { emit "rng " + i + "," + j + " " + r } }
}
}
sl()''')
s='\n'.join(p)
s=s.replace('try { r := sh([z for z in x..y][0:3])','try { if type_of(x) != 2 or type_of(y) != 2 or abs(y / 2 - x / 2) < 1000 { r := sh([z for z in x..y][0:3]) }')
print(s)
