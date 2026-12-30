# each kind of operator, let go of where it stands
ops={'add':'n + ("a" + i)','radd':'("a" + i) + n','less':'n < ("b" + i)','eq':'n == N()','text':'("x" + i) + n','len':'length(n)','call':'n("c" + i)','format':'f"{i}a{n}b{n}"',
'emit':'(proc() { emit [n, "a" + i] })()','print':'(proc() { emit n })()','listeq':'["a" + i, n] == ["a" + i, N()]','inlist':'n in ["q" + i, N(), "z"]','dicteq':'{a: "a" + i, b: n} == {a: "a" + i, b: N()}',
'listtext':'"" + ["a" + i, n, "b" + i]','dicttext':'"" + {a: "a" + i, b: n}','nested':'"" + [["a" + i, [n]], {k: [n]}]','cmplist':'["a" + i, n] < ["a" + i, N()]','rows':'[n + ("q" + i), n + 1]',
'aug':'(proc() { alloc m := n  m += "a" + i  return m })()','pow':'n ** ("a" + i)','in_':'n in {a: 1}','min':'[x for x in [n, N()] if x < N()]','same':'n != N()','cat':'"a" + i + n + "b" + n','sorted':'length([n, N()] + ["a" + i])',
'joined':'call_builtin("length", [n])','eqcall':'call_builtin("str_find", ["" + n, "a" + i])','match_':'(proc() { match n { case N(), 5 { return 1 } else { return 2 } } })()','tern':'n == 5 ? 1 : 2','str':'str_upper("a" + n)' }
pre=''';;;omg
class N {
    alloc v := 1
    proc __add__(o) { return ["add", co_rest([o])] }
    proc __radd__(o) { return ["radd", co_rest([o])] }
    proc __pow__(o) { return ["pow", co_rest([o])] }
    proc __cmp__(o) { return co_rest([o]) }
    proc __eq__(o) { return co_rest([o]) }
    proc __str__() { return co_rest(["t"]) }
    proc __len__() { return co_rest([5]) }
    proc __call__(i) { return co_rest([i]) }
}
alloc n := N()
proc work(i) { return %s }
'''
ends={'drop':'''for i in 0..20 { alloc c := co_make(proc() { return work(i) }) co_run(c) }
emit "ok"
''','fail':'''for i in 0..20 { alloc c := co_make(proc() { return work(i) }) co_run(c) try { co_fail(c, "OwnError: x") co_value(c) emit "no" } except e { if i == 0 { emit e } } }
emit "ok"
''','go':'''for i in 0..20 { alloc c := co_make(proc() { return work(i) }) try { alloc k := 0 loop co_run(c, i % 4 == 0 ? true : i % 4 == 1 ? "text" + i : i % 4 == 2 ? 3 : [i]) and k < 9 { k += 1 } emit "" + type_of(co_value(c)) } except e { emit e[:9] } }
''','raise':'''for i in 0..20 { try { alloc c := co_make(proc() { return work(i) }) co_run(c) raise("OwnError", "a" + i) } except e { } }
emit "ok"
'''}
import os
for o,x in ops.items():
    for e,y in ends.items(): open(f'dr/{o}-{e}.omg','w').write(pre%x+y)
