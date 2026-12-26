# writes the new cpu_run from templates, to keep the long reads and writes uniform
def rd4(b, o): return f"{b}[{o}] | {b}[{o} + 1] << 8 | {b}[{o} + 2] << 16 | {b}[{o} + 3] << 24"
def rd2(b, o): return f"{b}[{o}] | {b}[{o} + 1] << 8"
def rd8(b, o): return f"{b}[{o}] | " + " | ".join(f"{b}[{o} + {k}] << {8*k}" for k in range(1, 8))
def wr4(b, o, v): return f"{b}[{o}] := {v} & 255 {b}[{o} + 1] := {v} >> 8 & 255 {b}[{o} + 2] := {v} >> 16 & 255 {b}[{o} + 3] := {v} >> 24 & 255"
def wr2(b, o, v): return f"{b}[{o}] := {v} & 255 {b}[{o} + 1] := {v} >> 8 & 255"
L = []
def p(s): L.append(s)
M = "0xFFFFFFFF"
p('''# Runs until `cpu_cyc` reaches run_limit(). The processor's state lives in
# locals here and goes back to the globals at the end, and before anything that
# looks at it. The conditions are kept as the values they come from:
#   N is bit 31 of `fn`, Z is "fz is 0", C is `fc`, V is bit 31 of `fv`.
# `i` is the place of this operation in `code`, `at` of the next one. `left`
# counts the cycles down that remain until `until`: the time is `until` - `left`.
#
# Both operands, `x` and `y`, are read before it is known what they are for,
# while the processor works out where to jump. The branches of the long `if`
# leave their result in `v` and say in `next` what comes then:
#   0 write `v` to rd   1 nothing   2 go on at `target`, which costs a refill
#   3 go on at `target`
proc cpu_run() {
    alloc at := code_enter(cpu_pc)
    alloc until := run_limit()
    if at < 0 {
        # Not in kept memory: one instruction at a time.
        if cpu_cyc < until {
            if thumb_mode { exec_thumb() } else { exec_arm() }
        }
        return none
    }
    at := (at << 3) & 0xFFFF8
    alloc left := until - cpu_cyc
    alloc base := enter_base
    alloc shift := enter_shift & 3
    alloc here := enter_wait & 0xF0
    alloc fn := flag_n << 31
    alloc fz := 1 - flag_z
    alloc fc := flag_c
    alloc fv := flag_v << 31
    alloc outside := false                 # the last jump left the kept memory
    alloc target := 0
    idle_no := true

    loop left > 0 {
        alloc i := at & 0x3FFFF8''')
p(f"        alloc w := {rd8('code','i')}")
p('''        at := (i + 8) & 0xFFFF8
        alloc op := w & 127
        alloc d := ((w >> 16) & 31) << 2
        alloc a := ((w >> 21) & 31) << 2
        alloc b := ((w >> 26) & 31) << 2''')
p(f"        alloc x := {rd4('regs','a')}")
p(f"        alloc y := {rd4('regs','b')}")
p('''        alloc v := 0
        alloc next := 0
        left -= (w >> 8) & 255
''')
first = [True]
def op(cond, body, note=""):
    head = ("        if " if first[0] else "        } elif ") + cond + " {"
    first[0] = False
    if note: head = head.ljust(72) + "# " + note
    p(head)
    for l in body.strip("\n").split("\n"): p("            " + l if l else l)

NOW = "until - left - ((w >> 8) & 255)"
def slow_load(call, kind):
    k = f"{kind} | " if kind else ""
    return f'''cpu_cyc := {NOW}
    cpu_pc := base + (((i & 0xFFFF8) >> 3) << shift)
    v := {call}
    left := until - cpu_cyc - ((w >> 8) & 255) - ((tm_data[{k}here | (region & 15)] ^ 128) - 128)'''
def slow_store(call, kind):
    return f'''cpu_cyc := {NOW}
    cpu_pc := base + (((i & 0xFFFF8) >> 3) << shift)
    {call}
    left := cpu_cyc + ((w >> 8) & 255) + (tm_data[{kind} | here | (region & 15)] ^ 128) - 128
    until := run_limit()
    left := until - left'''
ADDR = f"a := (x + y + (w >> 32)) & {M}\nalloc region := a >> 24"
def load(size, sign, after=""):
    kind = "0x100" if size == 4 else ""
    k = f"{kind} | " if kind else ""
    rd = {4: rd4, 2: rd2, 1: lambda b, o: f"{b}[{o}]"}[size]
    m = {4: 0xC, 2: 0xE, 1: 0xF}[size]
    s = ADDR + f'''
if region == 3 {{
    alloc o := a & 0x7FF{m:X}
    v := {rd('iwram','o')}
}} elif region == 2 {{
    alloc o := a & 0x3FFF{m:X}
    v := {rd('ewram','o')}
    left -= (tm_data[{k}2 | here] ^ 128) - 128
}} elif region >= 8 and region < 13 and (a & 0x01FFFFF{m:X}) + {size-1} < length(rom) and (a & 0x01FFFF00) != 0 {{
    alloc o := a & 0x01FFFFF{m:X}
    v := {rd('rom','o')}
    left -= (tm_data[{k}here | region] ^ 128) - 128
}} else {{
    ''' + slow_load({4:"read32(a)",2:"read16(a)",1:"read8(a)"}[size], kind) + "\n}"
    return s + after
def store(size):
    k = "0x300" if size == 4 else "0x200"
    m = {4: 0xC, 2: 0xE, 1: 0xF}[size]
    wr = {4: wr4, 2: wr2, 1: lambda b, o, v: f"{b}[{o}] := {v} & 255"}[size]
    s = ADDR + f"\nv := {rd4('regs','d')}\nnext := 1" if size > 1 else ADDR + "\nv := regs[d]\nnext := 1"
    s += f'''
if region == 3 {{
    alloc o := a & 0x7FF{m:X}
    {wr('iwram','o','v')}
    if code_ram[o >> 5] != 0 {{ code_changed(o >> 5) }}
}} elif region == 2 {{
    alloc o := a & 0x3FFF{m:X}
    {wr('ewram','o','v')}
    if code_ram[1024 + (o >> 5)] != 0 {{ code_changed(1024 + (o >> 5)) }}
    left -= (tm_data[{k[:-1]}2 | here] ^ 128) - 128'''
    if size > 1: s += f'''
}} elif region == 6 and (a & 0x18000) != 0x18000 {{
    alloc o := a & 0x1FFF{m:X}
    {wr('vram','o','v')}
    left -= (tm_data[{k[:-1]}6 | here] ^ 128) - 128'''
    call = {4: "write32(a, v)", 2: "write16(a, v & 0xFFFF)", 1: "write8(a, v)"}[size]
    s += "\n} else {\n    " + slow_store(call, k) + "\n}"
    return s
I = f"(w >> 32) & {M}"
Z = f"((((y << ((w >> 32) & 63)) & {M}) ^ ((w >> 13) & 0x80000000)) - ((w >> 13) & 0x80000000)) >> ((w >> 38) & 63)"
adds = f"v := s & {M}\nfn := v\nfz := v\nfc := (s >> 32) & 1\nfv := (x ^ v) & (y ^ v)"
subs = f"v := s & {M}\nfn := v\nfz := v\nfc := ((s >> 32) & 1) ^ 1\nfv := (x ^ y) & (x ^ v)"
logic = "fn := v\nfz := v"

op("op == 1", load(4, 0, f"\nif (a & 3) != 0 {{ v := ((v >> ((a & 3) << 3)) | (v << (32 - ((a & 3) << 3)))) & {M} }}"), "LDR")
op("op == 2", f"v := {I}", "MOV rd, #imm")
op("op == 3", f"v := (x + y + (w >> 32)) & {M}", "ADD, MOV")
op("op == 4", f"y := {I}\nalloc s := x + y\n" + adds, "ADDS #imm")
op("op == 5", "alloc s := x + y\n" + adds, "ADDS")
op("op == 6", f"y := {I}\nalloc s := x - y\n" + subs, "SUBS #imm")
op("op == 7", "alloc s := x - y\n" + subs, "SUBS")
op("op == 8", f"y := {I}\nalloc s := x - y\n" + subs + "\nnext := 1", "CMP #imm")
op("op == 9", "alloc s := x - y\n" + subs + "\nnext := 1", "CMP")
op("op == 10", f"v := {I}\n" + logic, "MOVS #imm")
op("op == 11", "v := x\n" + logic, "MOVS")
op("op == 12", f"alloc s := x << ((w >> 32) & 31)\nv := s & {M}\n{logic}\nfc := (s >> 32) & 1", "LSLS #1..31")
op("op == 13", f"alloc n := (w >> 32) & 63\nv := x >> n\n{logic}\nfc := ((x << 1) >> n) & 1", "LSRS #1..32")
op("op == 14", f"alloc s := (x ^ 0x80000000) - 0x80000000\nalloc n := (w >> 32) & 63\nv := (s >> n) & {M}\n{logic}\nfc := ((s << 1) >> n) & 1", "ASRS #1..32")
BR = "left -= (w >> 16) & 255 at := (at + (w >> 32)) & 0xFFFF8"
op("op == 15", BR + "\nnext := 1", "B")
N = "(fn & 0x80000000)"; V = "(fv & 0x80000000)"; NV = "((fn ^ fv) & 0x80000000)"
conds = ["fz == 0","fz != 0","fc != 0","fc == 0",N+" != 0",N+" == 0",V+" != 0",V+" == 0","fc != 0 and fz != 0","fc == 0 or fz == 0",NV+" == 0",NV+" != 0","fz != 0 and "+NV+" == 0","fz == 0 or "+NV+" != 0"]
for k, c in enumerate(conds):
    op(f"op == {16+k}", f"if {c} {{ {BR} }}\nnext := 1", "BEQ and the other conditions" if k == 0 else "")
LINK = "if shift == 1 { v := (base + (at >> 2) + 2) | 1 } else { v := base + (at >> 1) }\nd := 56\n" + wr4("regs", "d", "v")
op("op == 30", LINK + "\n" + BR + "\nnext := 1", "BL inside the page")
op("op == 31", LINK + f"\ntarget := {I}\nnext := 2", "BL")
op("op == 32 or op == 73", f'''target := x
if op == 32 {{ thumb_mode := (target & 1) != 0 }}
if thumb_mode {{ target &= 0xFFFFFFFE }} else {{ target &= 0xFFFFFFFC }}
if here == 0 {{ bios_last_read := code_read32(base + (((at >> 3) + 1) << shift)) }}
next := 2''', "BX, MOV pc")
op("op == 33", store(4), "STR")
op("op == 34", load(1, 0), "LDRB")
op("op == 35", load(2, 0, f"\nif (a & 1) != 0 {{ v := ((v >> 8) | (v << 24)) & {M} }}"), "LDRH")
op("op == 36", store(1), "STRB")
op("op == 37", store(2), "STRH")
op("op == 38", load(1, 1, f"\nv := ((v ^ 128) - 128) & {M}"), "LDRSB")
op("op == 39", load(2, 1, f"\nif (a & 1) != 0 {{ v := (((v >> 8) ^ 128) - 128) & {M} }} else {{ v := ((v ^ 0x8000) - 0x8000) & {M} }}"), "LDRSH")
def block_copy(mem, to_mem):
    r = "a := (list & 15) << 2\n"
    if to_mem: r += f"v := {rd4('regs','a')}\n{wr4(mem,'o','v')}"
    else: r += f"v := {rd4(mem,'o')}\n{wr4('regs','a','v')}"
    return f"loop n > 0 {{\n" + "\n".join("    "+l for l in r.split("\n")) + "\n    list := list >> 4\n    o += 4\n    n -= 1\n}"
def ind(s, n=4): return "\n".join(" " * n + l if l else l for l in s.split("\n"))
HEADB = f'''alloc k := (w >> 32) & {M}
alloc base_at := (x + (k & 255) - 64) & 0xFFFFFFFC
alloc n := (k >> 16) & 31
alloc list := (i & 0xFFFF8) | 0x200000
list := {rd8('code','list')}
alloc region := base_at >> 24
alloc o := base_at & 0x7FFC
'''
def marks(first):
    return f'''alloc last := {first}((o + (n << 2) - 1) >> 5)
alloc p := {first}(o >> 5)
loop p <= last {{
    if code_ram[p] != 0 {{ code_changed(p) }}
    p += 1
}}'''
op("op == 40", HEADB + f'''d := a
v := (x + ((k >> 8) & 255) - 64) & {M}
if region == 3 and o + (n << 2) <= 0x8000 {{
{ind(marks(""))}
{ind(block_copy("iwram", True).replace("v :=","alloc s :=").replace(":= v ",":= s "))}
}} else {{
    cpu_cyc := until - left + timing_block_more(region & 15, n)
    cpu_pc := base + (((i & 0xFFFF8) >> 3) << shift)
    loop n > 0 {{
        a := (list & 15) << 2
        write32(base_at, {rd4('regs','a')})
        base_at := (base_at + 4) & {M}
        list := list >> 4
        n -= 1
    }}
    until := run_limit()
    left := until - cpu_cyc
}}''', "STM, PUSH")
op("op == 41", HEADB + f'''alloc with_pc := (k >> 24) & 1
alloc move := ((k >> 8) & 255) - 64
if move != 0 {{
    v := (x + move) & {M}
    {wr4('regs','a','v')}
}}
next := 1
if region == 3 and o + (n << 2) + 4 <= 0x8000 {{
{ind(block_copy("iwram", False))}
    if with_pc != 0 {{ target := {rd4('iwram','o')} }}
}} else {{
    cpu_cyc := until - left + timing_block_more(region & 15, n + with_pc)
    cpu_pc := base + (((i & 0xFFFF8) >> 3) << shift)
    loop n > 0 {{
        a := (list & 15) << 2
        v := read32(base_at)
        {wr4('regs','a','v')}
        base_at := (base_at + 4) & {M}
        list := list >> 4
        n -= 1
    }}
    if with_pc != 0 {{ target := read32(base_at) }}
    left := until - cpu_cyc
}}
if with_pc != 0 {{
    if shift == 1 {{ target &= 0xFFFFFFFE }} else {{ target &= 0xFFFFFFFC }}
    next := 2
}}''', "LDM, POP")
op("op == 42", "v := x & y\n" + logic, "ANDS, TST")
op("op == 43", "v := x | y\n" + logic, "ORRS")
op("op == 44", "v := x ^ y\n" + logic, "EORS, TEQ")
op("op == 45", f"v := x & (y ^ {M})\n" + logic, "BICS")
op("op == 46", f"v := x ^ {M}\n" + logic, "MVNS")
op("op == 47", f"v := (0 - x) & {M}\n{logic}\nfc := 0\nif x == 0 {{ fc := 1 }}\nfv := x & v", "NEGS")
op("op == 48", f'''x := (x ^ 0x80000000) - 0x80000000
y := (y ^ 0x80000000) - 0x80000000
v := (x * y) & {M}
{logic}
if y < 0 {{ y := -1 - y }}
alloc n := 4
if y < 256 {{ n := 1 }} elif y < 65536 {{ n := 2 }} elif y < 16777216 {{ n := 3 }}
left -= (tm_idle[here | n] ^ 128) - 128''', "MULS (THUMB)")
op("op == 49", f"v := x & (y | {I})".replace(f"| {I}", f"| ({I})"), "AND")
op("op == 50", f"v := x | y | ({I})", "ORR")
op("op == 51", f"v := x ^ (y | ({I}))", "EOR")
op("op == 52", f"v := x & ((y | ({I})) ^ {M})", "BIC")
op("op == 53", f"v := y ^ {M}", "MVN")
op("op == 54", f"v := (x - y) & {M}", "SUB")
op("op == 55", f"v := (y + (w >> 32) - x) & {M}", "RSB")
op("op == 56", f"v := (x << ((w >> 32) & 31)) & {M}", "MOV rd, rn LSL #1..31")
op("op == 57", "v := x >> ((w >> 32) & 63)", "MOV rd, rn LSR #1..32")
op("op == 58", f"v := (((x ^ 0x80000000) - 0x80000000) >> ((w >> 32) & 63)) & {M}", "MOV rd, rn ASR #1..32")
op("op == 59", f"v := (x + (y << ((w >> 32) & 31))) & {M}", "ADD rd, rn, rm LSL #1..31")
op("op == 60", f"y := {I}\nv := x & y\n{logic}\nif b != 0 {{ fc := y >> 31 }}", "ANDS #imm, TST #imm")
op("op == 61", f'''alloc n := y & 255
v := x
if n != 0 {{
    if n > 32 {{ n := 33 }}
    x := x << n
    v := x & {M}
    fc := (x >> 32) & 1
}}
{logic}''', "LSLS by a register")
op("op == 62", f'''alloc n := y & 255
v := x
if n != 0 {{
    if n > 32 {{ n := 33 }}
    fc := ((x << 1) >> n) & 1
    v := x >> n
}}
{logic}''', "LSRS by a register")
op("op == 63", f'''alloc n := y & 255
v := x
if n != 0 {{
    if n > 32 {{ n := 32 }}
    x := (x ^ 0x80000000) - 0x80000000
    fc := ((x << 1) >> n) & 1
    v := (x >> n) & {M}
}}
{logic}''', "ASRS by a register")
op("op == 64", f'''alloc n := y & 255
v := x
if n != 0 {{
    n &= 31
    v := ((x >> n) | (x << (32 - n))) & {M}
    fc := v >> 31
}}
{logic}''', "RORS by a register")
op("op == 65", "alloc s := x + y + fc\n" + adds, "ADCS")
op("op == 66", "alloc s := x - y - 1 + fc\n" + subs, "SBCS")
op("op == 67 or op == 91", f'''alloc c := fc
alloc ctl := w >> 32
if op == 91 {{
    y := ctl & {M}
    ctl := ((w >> 26) & 31) << 12
    if (w & 0x80000000) != 0 {{ c := y >> 31 }}
}} else {{
    alloc how := (ctl >> 8) & 15
    alloc n := ctl & 63
    if how == 6 {{
        n := regs[(ctl & 15) << 2]
        how := (ctl >> 17) & 3
        if n == 0 {{ how := 5 }}
        elif how == 3 {{
            n &= 31
            if n == 0 {{ n := 32 }}
        }}
        elif n > 32 {{
            n := 33
            if how == 2 {{ n := 32 }}
        }}
    }}
    if how == 0 {{
        y := y << n
        c := (y >> 32) & 1
        y &= {M}
    }} elif how == 1 {{
        c := ((y << 1) >> n) & 1
        y := y >> n
    }} elif how == 2 {{
        y := (y ^ 0x80000000) - 0x80000000
        c := ((y << 1) >> n) & 1
        y := (y >> n) & {M}
    }} elif how == 3 {{
        y := ((y >> n) | (y << (32 - n))) & {M}
        c := y >> 31
    }} elif how == 4 {{
        c := y & 1
        y := (y >> 1) | (fc << 31)
    }}
}}
alloc todo := (ctl >> 12) & 15
alloc s := 0
alloc sums := 0             # 1: x + y, 2: x - y, 3: y - x
if todo == 0 or todo == 8 {{ s := x & y }}
elif todo == 1 or todo == 9 {{ s := x ^ y }}
elif todo == 2 or todo == 10 {{ s := x - y sums := 2 }}
elif todo == 3 {{ s := y - x sums := 3 }}
elif todo == 4 or todo == 11 {{ s := x + y sums := 1 }}
elif todo == 5 {{ s := x + y + fc sums := 1 }}
elif todo == 6 {{ s := x - y - 1 + fc sums := 2 }}
elif todo == 7 {{ s := y - x - 1 + fc sums := 3 }}
elif todo == 12 {{ s := x | y }}
elif todo == 13 {{ s := y }}
elif todo == 14 {{ s := x & (y ^ {M}) }}
else {{ s := y ^ {M} }}
v := s & {M}
if (ctl & 0x10000) != 0 {{
    fn := v
    fz := v
    if sums == 0 {{ fc := c }}
    elif sums == 1 {{
        fc := (s >> 32) & 1
        fv := (x ^ v) & (y ^ v)
    }} else {{
        fc := ((s >> 32) & 1) ^ 1
        if sums == 2 {{ fv := (x ^ y) & (x ^ v) }} else {{ fv := (x ^ y) & (y ^ v) }}
    }}
}}''', "any other ARM operation")
DOWN = f"alloc z := {Z}\nif (w & 0x200000000000) != 0 {{ z := -z }}\n"
R18 = "alloc r := 72\n" + wr4("regs", "r", "s")
op("op == 68", DOWN + f"alloc s := (x + z) & {M}\n{R18}\nleft += 1\nat := (i & 0xFFFF8) | 0x200000\nnext := 1", "an address with an index")
op("op == 87", f"alloc s := x\n{R18}\nv := (x + (w >> 32)) & {M}\n{wr4('regs','d','v')}\nleft += 1\nat := (i & 0xFFFF8) | 0x200000\nnext := 1", "[rn], #imm")
op("op == 88", f"v := (x + (w >> 32)) & {M}\nalloc r := 72\n{wr4('regs','r','v')}\n{wr4('regs','d','v')}\nleft += 1\nat := (i & 0xFFFF8) | 0x200000\nnext := 1", "[rn, #imm]!")
op("op == 89", DOWN + f"alloc s := x\n{R18}\nv := (x + z) & {M}\n{wr4('regs','d','v')}\nleft += 1\nat := (i & 0xFFFF8) | 0x200000\nnext := 1", "[rn], rm")
op("op == 90", DOWN + f"v := (x + z) & {M}\nalloc r := 72\n{wr4('regs','r','v')}\n{wr4('regs','d','v')}\nleft += 1\nat := (i & 0xFFFF8) | 0x200000\nnext := 1", "[rn, rm]!")
op("op == 69", f'''alloc ctl := w >> 32
alloc todo := (ctl >> 8) & 15        # bit 0 flags, 1 add, 2 signed, 3 long
alloc z := (ctl & 15) << 2
z := {rd4('regs','z')}
alloc zs := (z ^ 0x80000000) - 0x80000000
alloc n := 4
alloc size := zs
if size < 0 and (todo & 12) != 8 {{ size := -1 - size }} elif size < 0 {{ size := z }}
if size < 256 {{ n := 1 }} elif size < 65536 {{ n := 2 }} elif size < 16777216 {{ n := 3 }}
if todo < 8 {{
    v := (((y ^ 0x80000000) - 0x80000000) * zs) & {M}
    if (todo & 2) != 0 {{
        v := (v + x) & {M}
        n += 1
    }}
    if (todo & 1) != 0 {{
        fn := v
        fz := v
    }}
}} else {{
    alloc low := 0
    if (todo & 4) != 0 {{
        alloc s := ((y ^ 0x80000000) - 0x80000000) * zs
        low := s & {M}
        v := (s >> 32) & {M}
    }} else {{
        alloc upper := y * (z >> 16)
        alloc s := y * (z & 0xFFFF) + ((upper & 0xFFFF) << 16)
        low := s & {M}
        v := (upper >> 16) + (s >> 32)
    }}
    n += 1
    if (todo & 2) != 0 {{
        low += x
        alloc s := {rd4('regs','d')}
        v := (v + s + (low >> 32)) & {M}
        low &= {M}
        n += 1
    }}
    {wr4('regs','a','low')}
    if (todo & 1) != 0 {{
        fn := v
        fz := v | low
    }}
}}
left -= (tm_idle[here | n] ^ 128) - 128''', "MUL, MLA and the long ones (ARM)")
s = f'''alloc cond := (w >> 26) & 31
alloc ok := true
'''
for k, c in enumerate(conds): s += ("if" if k == 0 else "elif") + f" cond == {k} {{ ok := {c} }}\n"
s += f'''next := 1
if ok {{
    if op == 70 {{
        target := {I}
        next := 2
    }} else {{
        {BR}
        if idle_no {{ idle_no := false }} elif left > 0 {{ left := 0 }}
    }}
}}'''
op("op == 70 or op == 71", s, "B out of the page, and waiting loops")
op("op == 74", "next := 1", "nothing")
op("op == 75", f'''cpu_pc := base + (((i & 0xFFFF8) >> 3) << shift)
cpu_cyc := until - left
flag_n := (fn >> 31) & 1
flag_z := 0
if fz == 0 {{ flag_z := 1 }}
flag_c := fc
flag_v := (fv >> 31) & 1
if thumb_mode {{ exec_thumb() }} else {{ exec_arm() }}
fn := flag_n << 31
fz := 1 - flag_z
fc := flag_c
fv := flag_v << 31
until := run_limit()
left := until - cpu_cyc
target := cpu_pc
next := 3''', "left to exec_arm and exec_thumb")
Zl = "alloc z := " + Z + "\n"
for k, (e, n) in enumerate([("x & z","AND"),("x ^ z","EOR"),("x - z","SUB"),("z - x","RSB"),("x + z","ADD"),("x | z","ORR"),(f"x & (z ^ {M})","BIC"),(f"z ^ {M}","MVN")]):
    op(f"op == {76+k}", Zl + f"v := ({e}) & {M}", n + " with a shift")
Zy = f"y := ({Z}) & {M}\n"
op("op == 84", Zy + "alloc s := x - y\n" + subs, "SUBS, CMP with a shift")
op("op == 85", Zy + f"alloc s := y - x\n" + subs.replace("(x ^ v)", "(y ^ v)"), "RSBS with a shift")
op("op == 86", Zy + "alloc s := x + y\n" + adds, "ADDS, CMN with a shift")
for k, c in enumerate(conds):
    op(f"op == {112+k}", f"if {c} {{ left += 1 at := (i & 0xFFFF8) | 0x100000 }} else {{ left -= (w >> 16) & 31 }}\nnext := 1", "a condition: run what is behind it, or nothing" if k == 0 else "")
op(" or ".join("op == %d"%k for k in [72]+list(range(92,112))+[126,127]), "next := 1", "no such operations; with them the C compiler need not check")
op("op == 0", "code_decode(i >> 3)\nat := i\nnext := 1", "not decoded yet")
p("        }")
p(f'''
        if next == 0 {{
            {wr4('regs','d','v')}
        }} elif next > 1 {{
            at := code_enter(target)
            if next == 2 {{ left -= enter_cost }}
            base := enter_base
            shift := enter_shift & 3
            here := enter_wait & 0xF0
            if at < 0 {{
                cpu_cyc := until - left
                outside := true
                left := 0
            }}
            at := (at << 3) & 0xFFFF8
        }}
    }}

    if not outside {{
        cpu_pc := base + ((at >> 3) << shift)
        cpu_cyc := until - left
    }}
    flag_n := (fn >> 31) & 1
    flag_z := 0
    if fz == 0 {{ flag_z := 1 }}
    flag_c := fc
    flag_v := (fv >> 31) & 1
}}''')
open("/tmp/w/newcpu.omg", "w").write("\n".join(L) + "\n")
print(len(L))
