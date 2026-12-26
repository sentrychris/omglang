G='/tmp/w/py/newcpu.py'; t=open(G).read()
def rep(a,b,n=1):
    global t
    c=t.count(a); assert c==n,(c,a[:300]); t=t.replace(a,b)
rep('''# `at` is the index of the next instruction in code_op, and `left` counts the
# cycles down that remain until `until`: the time is `until` - `left`.
''','''# `i` is the place of this operation in `code`, `at` of the next one. `left`
# counts the cycles down that remain until `until`: the time is `until` - `left`.
''')
rep('''#   0 write `v` to rd   1 nothing   2 run the operation behind a condition
#   3 run the operation behind an address   4 go on at `target`
''','''#   0 write `v` to rd   1 nothing   2 run the operation behind a condition
#   3 run the operation behind an address   4 go on at `target`
# There is one loop and one place that jumps, on purpose: with a second loop for
# the operations behind others, the C compiler worked out all conditions before
# each instruction.
''')
rep("    at := at & 131071\n    alloc left","    at := (at << 3) & 0xFFFF8\n    alloc left")
rep('''        alloc i := at << 3\'\'\')''','''        alloc i := at\'\'\')''')
i=t.index('p(f"        alloc w := {rd8'); j=t.index("first = [True]")
t=t[:i]+'''p(f"        alloc w := {rd8('code','i')}")
p(\'\'\'        at := (i + 8) & 0xFFFF8
        alloc op := w & 127
        alloc d := ((w >> 16) & 31) << 2
        alloc a := ((w >> 21) & 31) << 2
        alloc b := ((w >> 26) & 31) << 2\'\'\')
p(f"        alloc x := {rd4('regs','a')}")
p(f"        alloc y := {rd4('regs','b')}")
p(\'\'\'        alloc v := 0
        alloc next := 0
        left -= (w >> 8) & 255
\'\'\')
'''+t[j:]
rep('''    head = ("            if " if first[0] else "            } elif ") + cond + " {"''','''    head = ("        if " if first[0] else "        } elif ") + cond + " {"''')
rep('''p("                " + l if l else l)''','''p("            " + l if l else l)''')
t=t.replace("base + ((at - 1) << shift)","base + (((i & 0xFFFF8) >> 3) << shift)")
rep("at := (at + (w >> 32)) & 131071","at := (at + (w >> 32)) & 0xFFFF8")
rep("(base + ((at + 1) << 1)) | 1 }} else {{ v := base + (at << 2) }}" if "(base + ((at + 1) << 1)) | 1 }}" in t else "(base + ((at + 1) << 1)) | 1 } else { v := base + (at << 2) }","(base + (at >> 2) + 2) | 1 } else { v := base + (at >> 1) }")
rep("code_read32(base + ((at + 1) << shift))","code_read32(base + (((at >> 3) + 1) << shift))")
rep("alloc list := {rd8('code_ctl','i')}","alloc list := (i & 0xFFFF8) | 0x200000\nlist := {rd8('code','list')}")
rep('f"next := 1\\nif {c} {{ next := 2 }}"','f"if {c} {{ next := 2 }} else {{ left -= (w >> 16) & 31 next := 1 }}"')
rep('"a condition: do code_op2 or nothing"','"a condition: run what is behind it, or nothing"')
rep('"at := (at - 1) & 131071\\ncode_decode(at)\\nnext := 1"','"code_decode(i >> 3)\\nat := i\\nnext := 1"')
rep("cpu_cyc := until - left - ((w >> 16) & 255)\nflag_n","cpu_cyc := until - left\nflag_n")
i=t.index('p("            }")\np(f'); j=t.index("    if not outside {{")
t=t[:i]+'''p("        }")
p(f\'\'\'
        if next == 0 {{
            {wr4('regs','d','v')}
        }} elif next == 2 {{
            at := (i & 0xFFFF8) | 0x100000
        }} elif next == 3 {{
            at := (i & 0xFFFF8) | 0x200000
        }} elif next >= 4 {{
            at := code_enter(target)
            if next == 4 {{ left -= enter_cost }}
            base := enter_base
            shift := enter_shift
            here := enter_wait
            if at < 0 {{
                cpu_cyc := until - left
                outside := true
                left := 0
            }}
            at := (at << 3) & 0xFFFF8
        }}
    }}

'''+t[j:]
rep("cpu_pc := base + (at << shift)","cpu_pc := base + ((at >> 3) << shift)")
open(G,'w').write(t)
P='/home/user/omglang/tools/gb/gba_core.omg'; s=open(P).read()
def rep(a,b,n=1):
    global s
    c=s.count(a); assert c==n,(c,a[:200]); s=s.replace(a,b)
rep('''# The numbers lie in bytes, lowest first, which the compiler reads in one go.
# These three are the largest arrays of the program; see "static" in the README.
alloc code_op := bytes_repeat(0, 1048576)
alloc code_op2 := bytes_repeat(0, 1048576) # the operation behind a condition
alloc code_ctl := bytes_repeat(0, 1048576) # the operation behind an address, or a register list
''','''# The numbers lie in bytes, lowest first, which the compiler reads in one go.
# There are three layers of 1 MB, for some operations go on in another one at the
# same place: layer 0 has every instruction, layer 1 the operation behind a
# condition, layer 2 the one behind an address, or the register list of LDM and STM.
alloc code := bytes_repeat(0, 3145728)
''')
rep('''proc code_put(into, at, w) {
    alloc k := 0
    loop k < 8 {
        into[(at << 3) + k] := (w >> (k << 3)) & 255
        k += 1
    }
}''','''proc code_put(layer, at, w) {
    alloc k := 0
    loop k < 8 {
        code[(layer << 20) + (at << 3) + k] := (w >> (k << 3)) & 255
        k += 1
    }
}''')
s=s.replace("code_put(code_op, ","code_put(0, ").replace("code_put(code_op2, at, w - (f << 8))","XX").replace("code_put(code_ctl, ","code_put(2, ")
rep("        code_op[(at + i) << 3] := 0\n","        code[(at + i) << 3] := 0\n")
rep('''        alloc away := (target - (pc + step)) >> shift
        if away < 0 and away >= -16''','''        alloc away := ((target - (pc + step)) >> shift) << 3
        if away < 0 and away >= -128''')
rep('''    # The condition costs the fetch, so the operation behind it does not.
    if op == OP_ONE {
        code_put(code_op2, at, OP_ONE | (f << 16))
    } else {
        XX
    }
    return enc(OP_IF + cond, f, 0, 0, 0, 0)
''','''    # Costs nothing when the operation behind it runs, which has the whole cost.
    code_put(1, at, w)
    return enc(OP_IF + cond, 0, f, 0, 0, 0)
''')
rep("alloc plain := enc(op, cost - f, rd, 18, 16, 0)","alloc plain := enc(op, cost, rd, 18, 16, 0)")
rep("enc(op, cost - f, rd, 18, 16, 0))","enc(op, cost, rd, 18, 16, 0))")
s=s.replace("decode_moving(at, f, rn","decode_moving(at, rn")
for o in ("OP_POST, f, rn","OP_PRE, f, rn","OP_INDEX, f, 0","OP_POST_INDEX, f, rn","OP_PRE_INDEX, f, rn"): rep("enc("+o,"enc("+o.replace(" f,"," 0,"))
rep("Its slot in `code_op` has","Its slot in `code` has")
rep("112..125, by condition: do code_op2 or nothing","112..125, by condition: do what is in layer 1, or nothing")
rep("of the instruction in code_op, or -1","of the instruction in `code`, or -1")
rep("# Every instruction is taken apart once","# Every instruction is taken apart once")
open(P,'w').write(s)
