p='tools/browser/controls.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:90]))
    X=X.replace(a,b)
sub('''# A long round bar of which the first part is filled.
proc bar(x, y, w, h, part, colors) {
''','''# A long round bar of which the first part is filled, with colors[0] and the
# line colors[2]. From right to left, that is the part at the right.
proc bar(x, y, w, h, part, colors, rtl) {
    if rtl {
        colors := [colors[1], colors[0], colors[3], colors[2]]
        part := 1 - part
    }
''')
sub('''        if css.is_rtl(st) {
            part := 1 - part
        }
        alloc filled := (end / 2 + (wide - end) * part) / max(end, wide)
        alloc colors := [color, ink(PALE, "canvas"), off ? color : darker(color), ink(RIM, "text")]
        if css.is_rtl(st) {
            colors := [colors[1], colors[0], colors[3], colors[2]]
        }
        bar(at, y + (h - thick) // 2, floor(wide), thick, filled, colors)
        disc(at + end / 2 + (wide - end) * part, y + h / 2.0, end / 2, color)
''','''        bar(at, y + (h - thick) // 2, floor(wide), thick, (end / 2 + (wide - end) * part) / max(end, wide), [color, ink(PALE, "canvas"), off ? color : darker(color), ink(RIM, "text")], rtl)
        disc(at + end / 2 + (wide - end) * (rtl ? 1 - part : part), y + h / 2.0, end / 2, color)
''')
sub("thick, part, [color, PALE, darker(color), RIM])","thick, part, [color, ink(PALE, \"canvas\"), darker(color), ink(RIM, \"text\")], rtl)")
sub("[judged(node), PALE, 0xFFCBCBCB, 0xFFCBCBCB])","[ink(judged(node), \"accent\"), ink(PALE, \"canvas\"), ink(0xFFCBCBCB, \"text\"), ink(0xFFCBCBCB, \"text\")], rtl)")
sub('''        gfx.fill(x + 5, y + 6, w - 10, h - 12, 0xFF777777)
        gfx.fill(x + 6, y + 7, w - 12, h - 14, css''','''        alloc a := css.zoomed(5)
        alloc b := css.zoomed(6)
        gfx.fill(x + a, y + b, w - 2 * a, h - 2 * b, 0xFF777777)
        gfx.fill(x + a + 1, y + b + 1, w - 2 * a - 2, h - 2 * b - 2, css''')
sub('''    alloc z := css.zoomed(1.0)
    alloc w := floor(box.w)''','''    alloc z := css.zoomed(1.0)
    alloc rtl := css.is_rtl(st)
    alloc w := floor(box.w)''')
sub('''    alloc line := off ? OFF : on ? color : GREY
''','''    alloc line := off ? ink(OFF, "off") : on ? color : ink(GREY, "text")
''')
sub("disc(x + r, y + r, r - 1, WHITE)","disc(x + r, y + r, r - 1, ink(WHITE, \"canvas\"))")
sub("on ? line : off ? 0xFFF8F8F8 : WHITE)","on ? line : off ? ink(0xFFF8F8F8, \"canvas\") : ink(WHITE, \"canvas\"))")
sub("off ? 0xFFEDEDED : WHITE","off ? ink(0xFFEDEDED, \"canvas\") : ink(WHITE, \"canvas\")")
X=X.replace("gfx.round_rect(x, y, s, s, 2, ","gfx.round_rect(x, y, s, s, css.zoomed(2), ")
open(p,'w').write(X)
p='tools/browser/layout.omg'; X=open(p).read()
sub("many ? STEP_IN :","many ? css.zoomed(STEP_IN) :")
open(p,'w').write(X)
