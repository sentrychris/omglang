P='/home/user/omglang/tools/gb/gba_core.omg'; s=open(P).read()
def rep(a,b,n=1):
    global s
    c=s.count(a); assert c==n,(c,a[:200]); s=s.replace(a,b)
rep('''    loop x < end {
        alloc sx := x
        if mos > 1 {
            sx := x - x % mos
            if sx < x0 { sx := x0 }
        }
        alloc dx := sx - x0 - (bw >> 1)
        alloc tx := (pa * dx + tx0) >> 8
        alloc ty := (pc * dx + ty0) >> 8
        if tx >= 0 and tx < w and ty >= 0 and ty < h {
''','''    alloc px := pa * (x - x0 - (bw >> 1)) + tx0
    alloc py := pc * (x - x0 - (bw >> 1)) + ty0
    loop x < end {
        if mos > 1 {
            alloc sx := x - x % mos
            if sx < x0 { sx := x0 }
            px := pa * (sx - x0 - (bw >> 1)) + tx0
            py := pc * (sx - x0 - (bw >> 1)) + ty0
        }
        alloc tx := px >> 8
        alloc ty := py >> 8
        px += pa
        py += pc
        # Widths and heights are powers of two.
        if ((tx & -w) | (ty & -h)) == 0 {
''')
i=s.index("proc obj_collect() {"); j=s.index("\n}\n",i)+3
p=s[i:j]
def r2(a,b):
    global p
    assert p.count(a)==1,(p.count(a),a); p=p.replace(a,b)
r2("proc obj_collect() {\n    oam_changed := false\n    obj_windows := 0\n    alloc i := 0\n","proc obj_collect(first) {\n    oam_changed := false\n    obj_first := first\n    obj_windows := 0\n    alloc i := first\n")
r2("        obj_level[i] := level\n        i += 1\n    }\n    alloc level := 3\n    loop level >= 0 {\n        i := 127\n        loop i >= 0 {\n            if obj_level[i] == level {\n",'''        obj_level[i] := level
        i += 1
    }
    # Behind each other by priority, and the last one first.
    alloc n3 := 0
    alloc n2 := 0
    alloc n1 := 0
    alloc n0 := 0
    i := 127
    loop i >= 0 {
        alloc level := obj_level[i]
        if level == 0 { obj_order[n0] := i n0 += 1 }
        elif level == 1 { obj_order[128 + n1] := i n1 += 1 }
        elif level == 2 { obj_order[256 + n2] := i n2 += 1 }
        elif level == 3 { obj_order[384 + n3] := i n3 += 1 }
        i -= 1
    }
    alloc level := 3
    loop level >= 0 {
        alloc k := level << 7
        alloc last := k + n0
        if level == 1 { last := k + n1 }
        elif level == 2 { last := k + n2 }
        elif level == 3 { last := k + n3 }
        loop k < last {
            i := obj_order[k]
            k += 1
            if i >= 0 {
''')
r2("                    if y < 160 {\n","                    if y >= first and y < 160 {\n")
r2("                    n -= 1\n                }\n            }\n            i -= 1\n        }\n","                    n -= 1\n                }\n            }\n        }\n")
s=s[:i]+p+s[j:]
rep("alloc oam_changed := true\n","alloc oam_changed := true\nalloc obj_first := 0                       # the lists below are right from this line on\nalloc obj_order := list_repeat(0, 512)\n")
rep("    if oam_changed { obj_collect() }\n","    if oam_changed or y < obj_first { obj_collect(y) }\n")
open(P,'w').write(s)
