p='tools/browser/paint.omg'; X=open(p).read()
a=X.index("# The lines of a box that end with three dots"); b=X.index("proc lines_of(box, ax, ay) {")
X=X[:a]+'''# The lines of a box that end with three dots, because they are too long or the
# last that shows (see find_line() in layout.omg): [the pieces that do not show,
# the one that is the last to, as much of that one as shows, the dots] each, and
# false for the other lines. The dots are at the right end, or at the left one
# where a line is read from the right.
proc shorten(box) {
    alloc out := []
    alloc rtl := css.is_rtl(box.st)
    alloc edge := rtl ? box.bl + box.pl : box.w - box.br - box.pr
    alloc any := false
    for n, line in box.lines {
        alloc list := line[3]
        append(out, false)
        # in the order in which they are read
        alloc shown := [i for i, fr in list if fr[0] != 2]
        if rtl {
            shown := by_right_end(list, shown)
        }
        alloc last := length(shown) - 1
        # how far a piece is over the edge, or how much room there still is
        alloc stop := not rtl and length(line) > 4 ? line[4] : edge
        alloc given := has_key(box, "dots") and box.dots == n
        if not given and (last < 0 or not has_key(box, "trims") or (rtl ? begin_of(list[shown[last]]) >= stop - 0.5 : end_of(list[shown[last]]) <= stop + 0.5)) {
            continue
        }
        any := true
        alloc f := lay.font_of(box.st)
        alloc wide := font.measure(f, DOTS, 0, 1)
        alloc dots := {st: box.st, node: box.node, link: false, kind: lay.K_TEXT}
        if last < 0 {
            alloc x := rtl ? box.w - box.br - box.pr - wide : box.bl + box.pl
            out[n] := [[], -1, false, [1, x, line[2], wide, f, DOTS, 0, 1, dots, 0]]
        }
        alloc gone := []
        loop last >= 0 {
            alloc fr := list[shown[last]]
            alloc left := cut_piece(fr, (rtl ? end_of(fr) - stop : stop - begin_of(fr)) - wide, last == 0, rtl)
            if left != false {
                alloc x := rtl ? begin_of(left) - wide : end_of(left)
                out[n] := [gone, shown[last], left, [1, x, line[2], wide, f, DOTS, 0, 1, dots, 0]]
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
proc end_of(fr) { return fr[0] == 1 ? fr[1] + fr[3] : fr[1].x + fr[1].w }

# Pieces of a line, what stands furthest to the right first.
proc by_right_end(list, which) {
    alloc out := []
    for i in which {
        alloc k := length(out)
        append(out, i)
        loop k > 0 and end_of(list[out[k - 1]]) < end_of(list[i]) {
            out[k] := out[k - 1]
            k -= 1
        }
        out[k] := i
    }
    return out
}

# As much of a piece as there is room for: of the first in the line at least a
# letter, false when nothing of another fits. What goes is what is furthest from
# where the line begins: the end of a text that runs the same way as the line,
# and the beginning of any other.
proc cut_piece(fr, room, first, rtl) {
    if fr[0] != 1 {
        return first or room >= fr[1].w ? fr : false
    }
    if room >= fr[3] {
        return fr
    }
    alloc line := length(fr) > 10 ? fr[10] : none
    alloc turned := line != none and line.base == 1
    alloc more := length(fr) > 9 ? fr[9] : 0
    alloc whole := line == none ? none : font.run(fr[4], fr[5][fr[6]:fr[7]], 0, fr[7] - fr[6], turned)
    # how wide the characters before `c` are
    proc before(c) {
        if whole == none {
            return font.measure(fr[4], fr[5], fr[6], c) + more * (c - fr[6])
        }
        alloc at := font.caret(whole, c - fr[6])
        return turned ? whole.width - at : at
    }
    alloc cuts := [fr[6]]
    loop cuts[length(cuts) - 1] < fr[7] {
        append(cuts, min(fr[7], unicode.step_on(fr[5], cuts[length(cuts) - 1])))
    }
    alloc n := length(cuts) - 1
    alloc k := 0
    alloc w := 0
    loop k < n {
        alloc now := turned == rtl ? before(cuts[k + 1]) : fr[3] - before(cuts[n - 1 - k])
        if now > room and (k > 0 or not first) {
            break
        }
        w := now
        k += 1
        if now > room {
            break
        }
    }
    if k == 0 {
        return false
    }
    alloc out := [*fr]
    out[1] := rtl ? fr[1] + fr[3] - w : fr[1]
    out[3] := w
    if turned == rtl {
        out[7] := cuts[k]
    } else {
        out[6] := cuts[n - k]
    }
    if line != none {
        out[10] := font.run(fr[4], fr[5][out[6]:out[7]], 0, out[7] - out[6], turned)
        out[10].cells := []
    }
    return out
}

'''+X[b:]
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:70]))
    X=X.replace(a,b)
sub('''                alloc dots := short[2]
''','''                alloc dots := short[3]
''')
sub('''                } elif short[1] != false {
                    # they belong to what they follow''','''                } elif short[2] != false {
                    # they belong to what they follow''')
sub("note(short[1][short[1][0] == 1 ? 8 : 1],","note(short[2][short[2][0] == 1 ? 8 : 1],")
sub('''        if k > short[0] and t != 2 {
            return false
        }
        if t == 1 and k == short[0] {
            fr := short[1]
        }''','''        if k in short[0] and t != 2 {
            return false
        }
        if t == 1 and k == short[1] {
            fr := short[2]
        }''')
sub('''import "../draw/font.omg" as font
''','''import "../draw/font.omg" as font
import "../draw/unicode.omg" as unicode
''')
sub('''    alloc still := is_still(node)
''','''    alloc still := lay.is_still(node)
''')
a=X.index("# Does an element stay where it is in the window when the page scrolls?"); b=X.index("# What stands on one line becomes one rectangle.")
X=X[:a]+X[b:]
# marker at the right
sub('''    alloc y := ay + base
    alloc c := ink ? BLACK : tint(css.color(st, "-webkit-text-fill-color"))
    if mark.bullet != false {
        x -= u.starts_with(mark.bullet, "disclosure") ? f.px * 1.06 : floor(f.asc * 2 / 3) + 7
        return bullet(mark.bullet, x, y, f, c)
    }
    alloc pieces := []
    alloc wide := mark.picture ? 7 : 0
    for k in mark.box.kids {
        alloc size := k.kind == 3 ? [font.measure(f, k.raw, 0, length(k.raw)), 0] : pictures.natural(k.node.img)
        append(pieces, [k, size[0], size[1]])
        wide += size[0]
    }
    x -= wide
    for piece in pieces {
        alloc k := piece[0]
        if k.kind == 3 {
            append(cmds, [2, x, y, f, k.raw, 0, length(k.raw), c, 0])
''','''    alloc y := ay + base
    alloc c := ink ? BLACK : tint(css.color(st, "-webkit-text-fill-color"))
    if mark.bullet != false {
        # a disc is as far from the text as the seven pixels in Chromium
        alloc folds := u.starts_with(mark.bullet, "disclosure")
        alloc size := (floor(f.asc * 2 / 3) + 1) // 2
        if rtl {
            x += folds ? f.px * 0.4 : floor(f.asc * 2 / 3) + css.zoomed(7) - size
        } else {
            x -= folds ? f.px * 1.06 : floor(f.asc * 2 / 3) + css.zoomed(7)
        }
        return bullet(mark.bullet, x, y, f, c)
    }
    alloc pieces := []
    alloc wide := mark.picture ? css.zoomed(7) : 0
    for k in mark.box.kids {
        alloc size := [0, 0]
        if k.kind == 3 {
            alloc l := font.line_of(f, k.raw, 0, length(k.raw), rtl ? font.FROM_RIGHT : font.FROM_LEFT)
            append(pieces, [k, l.width, 0, l])
            wide += l.width
        } else {
            size := pictures.natural(k.node.img)
            append(pieces, [k, css.zoomed(size[0]), css.zoomed(size[1]), none])
            wide += css.zoomed(size[0])
        }
    }
    if rtl {
        x += mark.picture ? css.zoomed(7) : 0
        pieces := [pieces[length(pieces) - 1 - i] for i in 0..length(pieces)]
    } else {
        x -= wide
    }
    for piece in pieces {
        alloc k := piece[0]
        if k.kind == 3 {
            append(cmds, [26, x, y, f, piece[3], c])
''')
open(p,'w').write(X)
