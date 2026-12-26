import re
p='tools/browser/paint.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:70]))
    X=X.replace(a,b)
sub('''        append(cmds, [12, x, y, f, fr[10], c, b, fr[6], fr[7], w, line])
    } elif fr[7] > fr[6] {
        for one in shades == "none" ? [] : shades {
            alloc order := [2, x + one[1], y + one[2], f, fr[5], fr[6], fr[7], one[5], fr[9]]
''','''        for one in shades == "none" ? [] : shades {
            alloc order := [26, x + one[1], y + one[2], f, fr[10], one[5]]
            if one[3] <= 0 {
                append(cmds, order)
            } else {
                filtered([order], [["blur", one[3] / 2.0]])
            }
        }
        append(cmds, ink ? [26, x, y, f, fr[10], c] : [26, x, y, f, fr[10], c, b, fr[6], fr[7], w, line])
    } elif fr[7] > fr[6] {
        for one in shades == "none" ? [] : shades {
            alloc order := [2, x + one[1], y + one[2], f, fr[5], fr[6], fr[7], one[5], fr[9]]
''')
sub('''        append(cmds, [2, x, y, f, fr[5], fr[6], fr[7], c, fr[9], b, w, line])
        if length(fr) > 11''','''        append(cmds, ink ? [2, x, y, f, fr[5], fr[6], fr[7], c, fr[9]] : [2, x, y, f, fr[5], fr[6], fr[7], c, fr[9], b, w, line])
        if not ink and length(fr) > 11''')
sub("                text_piece(fr, drawn_line[1], drawn_line[2])","                text_piece(fr, drawn_line[1], drawn_line[2], 0)")
sub("                    text_piece(dots, ax, ay)","                    text_piece(dots, ax, ay, 0)")
sub("            text_piece(fr, ax, ay)\n","            text_piece(fr, ax, ay, box.line_no + n)\n")
sub('''proc pieces_of_lines(box, ax, ay) {
''','''proc pieces_of_lines(box, ax, ay) {
    if not noting {
        box.line_no := nlines
        nlines += length(box.lines)
    }
''')
sub("alloc nlines := 0              # counts the lines of text that were painted\n","")
sub('''alloc pick := 0x553584E4 ''','''alloc nlines := 0              # counts the lines of text that were painted; a box says in line_no where its own begin
alloc pick := 0x553584E4 ''')
sub('''        } elif t == 2 {
            alloc px := c[3].px
            at := [c[1] - px, c[2] - px * 1.5, c[1] + font.measure(c[3], c[4], c[5], c[6]) + c[8] * (c[6] - c[5]) + px, c[2] + px]
''','''        } elif t == 2 or t == 26 {
            alloc px := c[3].px
            at := [c[1] - px, c[2] - px * 1.5, c[1] + (t == 26 ? c[4].width : font.measure(c[3], c[4], c[5], c[6]) + c[8] * (c[6] - c[5])) + px, c[2] + px]
''')
sub('''        if c[0] == 10 or c[0] == 20 or''','''        if c[0] == 10 or c[0] == 20 or c[0] == 2 and length(c) > 9 or c[0] == 26 and length(c) > 6 or''')
sub('''        if t == 12 {
            alloc ly''','''        if t == 26 {
            alloc ly''')
# draw: no second list
sub("    run(pinned, vx, vy, vx, vy, vw, vh)\n","")
# places
a=X.index("# Where the element is, as rectangles for a ring"); b=X.index("# What stands on one line becomes one rectangle.")
X=X[:a]+'''# Where the element is, as rectangles for a ring: one for each line that it
# is on. Empty when it cannot be seen.
proc places_of(root, node) {
    alloc at := root == false or node == false ? false : rect_of(root, node)
    if at == false {
        return []
    }
    alloc still := is_still(node)
    alloc shown := still ? rolls.shown() : [0, 0]
    alloc out := []
    alloc all := length(at[9]) == 0 ? [[at[0], at[1], at[0] + at[2], at[1] + at[3]]] : [p[1] for p in at[9]]
    for r in all {
        if r[2] > r[0] and r[3] > r[1] {
            add_place(out, [r[0] - shown[0], r[1] - shown[1], r[2] - shown[0], r[3] - shown[1], still])
        }
    }
    return out
}
# Does an element stay where it is in the window when the page scrolls?
proc is_still(node) {
    alloc at := node
    loop at != false {
        if has_key(at, "style") and at.style != false and css.get(at.style, "position") == "fixed" {
            return true
        }
        at := dom_up(at)
    }
    return false
}
'''+X[b:]
a=X.index("# Every piece of text on the page, in the order it is painted: [pinned, x,"); b=X.index("# What is under the point (x, y) of the window's page area: the\n# link")
X=X[:a]+'''# Every piece of text on the page, in the order it is painted: [pinned, x,
# baseline, font, characters, from, to, gap, line, right end].
proc texts() {
    alloc out := []
    for still, list in painted() {
        for c in list {
            if c[0] == 2 {
                append(out, [still == 1, c[1], c[2], c[3], c[4], c[5], c[6], c[8], false, c[1] + c[10]])
            } else {
                append(out, [still == 1, c[1], c[2], c[3], c[4].list, c[4].from, c[4].to, 0, c[4], c[1] + c[9]])
            }
        }
    }
    return out
}

# The orders for the texts of the page, where they are seen now: those that
# scroll with it, and those that do not.
proc painted() {
    alloc out := [[], []]
    seen_texts(main, 0, 0, false, out, 0)
    return out
}
proc seen_texts(list, dx, dy, m, out, still) {
    alloc keep := []
    for c in list {
        alloc t := c[0]
        if t == 4 {
            append(keep, [dx, dy])
            if length(c) > 6 and c[6] != false {
                alloc by := rolls.shift(c[6])
                dx += by[0]
                dy += by[1]
            }
        } elif t == 5 {
            [dx, dy] := list_pop(keep)
        } elif t == 25 {
            seen_texts(c[5], 0, 0, false, out, 1)
        } elif t == 19 {
            seen_texts(c[5], dx, dy, m, out, still)
        } elif t == 16 {
            alloc way := path.times(moves.shift(dx, dy), c[5])
            seen_texts(c[6], 0, 0, m == false ? way : path.times(m, way), out, still)
        } elif t == 2 and length(c) > 9 or t == 26 and length(c) > 6 {
            if dx == 0 and dy == 0 and m == false {
                append(out[still], c)
                continue
            }
            alloc one := [*c]
            alloc x := c[1] + dx
            alloc y := c[2] + dy
            one[1] := m == false ? x : m[0] * x + m[2] * y + m[4]
            one[2] := m == false ? y : m[1] * x + m[3] * y + m[5]
            append(out[still], one)
        }
    }
    return true
}

'''+X[b:]
a=X.index("# Is there text at the point (x, y) of the window's page area which can be"); b=X.index("proc set_caret(on)")
X=X[:a]+'''# Is there text at the point (x, y) of the window's page area which can be
# selected?
proc is_text(x, y, sx, sy) {
    for still, list in painted() {
        alloc px := still == 0 ? x + sx : x
        alloc py := still == 0 ? y + sy : y
        for c in list {
            alloc run := c[0] == 26
            alloc box := run ? c[6] : c[9]
            if px >= c[1] and py >= c[2] - c[3].asc and py < c[2] + c[3].desc and px < c[1] + (run ? c[9] : c[10]) and box.node != false {
                return css.get(box.st, "user-select") != "none"
            }
        }
    }
    return false
}

'''+X[b:]
# clear of places
sub('''    first += places == false ? 0 : length(places)
    places := false
    return true
''','''    first += places == false ? 0 : length(places)
    places := false
    chosen.forget()
    return true
''')
# dots at the left end
sub('''    alloc out := []
    alloc edge := box.w - box.br - box.pr
    alloc any := false
''','''    alloc out := []
    if css.is_rtl(box.st) {
        return shorten_left(box)
    }
    alloc edge := box.w - box.br - box.pr
    alloc any := false
''')
sub('''alloc DOTS := [0x2026]
''','''# The same for a box that is written from right to left: the dots are at its
# left end.
proc shorten_left(box) {
    alloc out := []
    alloc any := false
    alloc edge := box.bl + box.pl
    for n, line in box.lines {
        append(out, false)
        alloc shown := [i for i, fr in line[3] if fr[0] != 2]
        shown := sort(shown, proc(a, b) { return begin_of(line[3][a]) > begin_of(line[3][b]) })
        alloc given := has_key(box, "dots") and box.dots == n
        alloc last := length(shown) - 1
        if not given and (last < 0 or not has_key(box, "trims") or begin_of(line[3][shown[last]]) >= edge - 0.5) {
            continue
        }
        alloc f := lay.font_of(box.st)
        alloc wide := font.measure(f, DOTS, 0, 1)
        alloc dots := {st: box.st, node: box.node, link: false, kind: lay.K_TEXT}
        any := true
        if last < 0 {
            out[n] := [[], -1, false, [1, box.w - box.br - box.pr - wide, line[2], wide, f, DOTS, 0, 1, dots, 0]]
            continue
        }
        alloc gone := []
        loop last >= 0 {
            alloc fr := line[3][shown[last]]
            alloc end := fr[0] == 1 ? fr[1] + fr[3] : fr[1].x + fr[1].w
            alloc left := cut_left(fr, end - edge - wide, last == 0)
            if left != false {
                out[n] := [gone, shown[last], left, [1, begin_of(left) - wide, line[2], wide, f, DOTS, 0, 1, dots, 0]]
                break
            }
            append(gone, shown[last])
            last -= 1
        }
    }
    return any ? out : false
}

alloc DOTS := [0x2026]

proc begin_of(fr) { return fr[0] == 1 ? fr[1] : fr[1].x }
''')
open(p,'w').write(X)
