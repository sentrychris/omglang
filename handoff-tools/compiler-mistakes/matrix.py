import sys, itertools
# Operators and builtins over a table of awkward values. mode: dyn | lit | typed
VALS = ['none','true','false','0','1','-1','2','3','7','-7','10','63','64','65','255','256','-256','65535','2147483647','2147483648','-2147483648','4294967295','4294967296','4611686018427387904','4611686018427387903','-4611686018427387904','9007199254740991','9007199254740992','9007199254740993','9223372036854775807','(-9223372036854775807 - 1)',
 '0.0','-0.0','0.5','1.0','-1.5','2.0','2.5','3.5','7.3','0.1','1e16','1e17','1e18','9007199254740992.0','9223372036854775807.0','-9223372036854775808.0','1e300','-1e300','5e-324','1e400','-1e400','(1e400 - 1e400)',
 '""','"a"','"ab"','"5"','"-3"','"2.5"','"é"','"aé€😀b"','"\\0"','"a\\0b"','"1e3"','" 1"','"nan"','"inf"','"9223372036854775808"','"-9223372036854775808"','"true"',
 '[]','[1]','[1, 2, 3]','[1.0, 2]','["a"]','[[1], none]','bytes_repeat(0, 0)','to_bytes([1])','to_bytes([1, 2, 3])','to_bytes([255, 0, 200])',
 '{}','{a: 1}','{"1": 2, "": 3}','freeze({a: 1})','{b: [1], a: {}}','fun','K','k','k.m']
BIN = ['+','-','*','/','//','%','**','<<','>>','&','|','^','==','!=','<','<=','>','>=','and','or','??','in','not in','is','is not']
UN = ['-','+','~','not ']
HEAD = open('/home/user/omglang/tests/fuzz/prelude.omg').read()
HEAD = HEAD.split('alloc SOURCE := "',1)[1].rsplit('"',1)[0].replace('\\"','"').replace('\\\\','\\')
HEAD += '''
proc fun(x) { return x }
class K { alloc f := 1 proc m(a) { return a } }
alloc k := K()
proc kind(e) { alloc c := str_find(e, ":") return c < 0 ? e : e[0:c] }
'''
def dyn():
    p=[HEAD]
    p.append('proc vals() { return [' + ', '.join(VALS) + '] }')
    for i,o in enumerate(BIN):
        p.append(f'proc b{i}(a, b) {{ return a {o} b }}')
        p.append(f'proc c{i}(a, b) {{ if a {o} b {{ return 1 }} return 0 }}')
    for i,o in enumerate(UN):
        p.append(f'proc u{i}(a) {{ return {o}a }}')
    p.append('''proc two(name, f) {
  alloc xs := vals()
  alloc i := 0
  loop i < length(xs) {
    alloc j := 0
    alloc parts := []
    loop j < length(xs) {
      alloc a := vals()[i]
      alloc b := vals()[j]
      alloc r := ""
      try { r := show(f(a, b)) } except e { r := kind(e) }
      emit name + " " + i + "," + j + " " + r
      j += 1
    }
    i += 1
  }
}
proc one(name, f) {
  for i, a in vals() {
      alloc r := ""
      try { r := show(f(a)) } except e { r := kind(e) }
      emit name + " " + i + " " + r
  }
}''')
    p.append('proc run() {')
    for i,o in enumerate(BIN):
        p.append(f'two("{o}", b{i}) two("if{o}", c{i})')
    for i,o in enumerate(UN):
        p.append(f'one("{o}", u{i})')
    p.append('}\nrun()')
    return '\n'.join(p)
def lit(side, vals, ops, typed=False):
    p=[HEAD]
    p.append('proc vals() { return [' + ', '.join(VALS) + '] }')
    n=0; calls=[]
    for o in ops:
        for v in vals:
            e = f'x {o} {v}' if side=='r' else f'{v} {o} x'
            p.append(f'proc l{n}(x) {{ return {e} }}')
            p.append(f'proc m{n}(x) {{ if {e} {{ return 1 }} else {{ return 0 }} }}')
            t=e.replace('"',"'").replace('\\','/').replace('{','(').replace('}',')')
            calls.append(f'one("{t}", l{n}) one("if {t}", m{n})')
            n+=1
    p.append('''proc one(name, f) {
  for i, a in vals() {
      alloc r := ""
      try { r := show(f(a)) } except e { r := kind(e) }
      emit name + " " + i + " " + r
  }
}''')
    p.append('proc run() {\n'+'\n'.join(calls)+'\n}\nrun()')
    return '\n'.join(p)
def names(src): return src
m=sys.argv[1]
if m=='dyn': print(dyn())
else:
    lv=['0','1','-1','2','3','8','-8','7','10','64','255','256','4294967296','4611686018427387904','9223372036854775807','0.0','0.5','2.0','1e18','""','"a"','"5"','none','true','false','[]','[1]','{}']
    o=BIN
    if len(sys.argv)>2: lv=lv[int(sys.argv[2])::int(sys.argv[3])]
    print(lit(m, lv, o))
