import re
p='tools/browser/paint.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:90]))
    X=X.replace(a,b)
sub('''    if nid < 0 {
        return node != false and has_key(node, "uid") and node.uid == 0 - nid
    }
''','')
sub('''# A number below 0 is that of the browser (.uid) for a node that scripts
# have none for.
''','')
sub('lay.is_still(node)','is_still(node)')
sub('''# What stands on one line becomes one rectangle.
''','''# Does an element stay where it is in the window when the page scrolls?
proc is_still(node) {
    alloc at := node
    loop at != false {
        if has_key(at, "style") and type_of(at.style) == 6 and css.get(at.style, "position") == "fixed" {
            return true
        }
        at := flat.up(at)
    }
    return false
}
# What stands on one line becomes one rectangle.
''')
sub('''    alloc focused := focus != 0 and has_key(node, "uid") and node.uid == focus
''','''    alloc focused := has_keys(node)
''')
sub('''        alloc lines := wrap_text(cps, f, max(1, cw - 15))
        alloc ly := cy + lay.line_of(st)[0]
        alloc caret := -1''','''        cps := shown_text(node)
        n := length(cps)
        alloc room := field_room(node, x, y, box.w)
        cw := room[2]
        alloc lines := font.wrap(f, cps, 0, n, cw, 8)
        alloc [above, high] := lay.line_of(st)
        alloc caret := -1''')
sub('''        node.above := field_y(node, length(lines) * f.line, ch, in_line * f.line, f.line)
        alloc ly := cy + f.asc - node.above
''','''        node.above := field_y(node, length(lines) * high, ch, in_line * high, high)
        alloc ly := cy + above - node.above
''')
sub("            ly := ly + lay.line_of(st)[1]\n","            ly := ly + high\n")
sub('''        gfx.clip(k0, k1, plain ? k2 : max(k0, min(k2, x + floor(box.w) - box.br - 16)), k3)
        gfx.text(f, cps, 0, n, plain ? cx : cx + 4, base, color)
''','''        alloc l := field_line(st, f, cps, 0, n)
        alloc side := plain ? 0 : css.zoomed(4)
        alloc room := plain ? 0 : css.zoomed(16)
        if css.is_rtl(st) {
            gfx.clip(max(k0, min(k2, x + box.bl + room)), k1, k2, k3)
            gfx.line(l, cx + cw - side - l.width, base, color)
        } else {
            gfx.clip(k0, k1, max(k0, min(k2, x + floor(box.w) - box.br - room)), k3)
            gfx.line(l, cx + side, base, color)
        }
''')
sub('''        alloc words := utf8.cps("Choose File")
        alloc wide := floor(font.measure(f, words, 0, length(words))) + 16
        gfx.round_rect(cx, cy, wide, 21, 3, 0, 0xFFEFEFEF)
        gfx.round_rect(cx, cy, wide, 21, 3, 1, 0xFF767676)
        gfx.text(f, words, 0, length(words), cx + 8, cy + 3 + f.asc, 0xFF000000)
        gfx.text(f, cps, 0, n, cx + wide + 4, cy + 3 + f.asc, color)
''','''        alloc rtl := css.is_rtl(st)
        alloc words := utf8.cps(say.of("Choose File"))
        alloc says := field_line(st, f, words, 0, length(words))
        alloc name := field_line(st, f, cps, 0, n)
        alloc wide := floor(says.width) + css.zoomed(16)
        alloc left := rtl ? cx + cw - wide : cx
        alloc colors := css.wishes.colors
        gfx.round_rect(left, cy, wide, css.zoomed(21), css.zoomed(3), 0, colors == false ? 0xFFEFEFEF : colors.canvas)
        gfx.round_rect(left, cy, wide, css.zoomed(21), css.zoomed(3), 1, colors == false ? 0xFF767676 : colors.text)
        gfx.line(says, left + css.zoomed(8), cy + css.zoomed(3) + f.asc, colors == false ? 0xFF000000 : colors.text)
        gfx.line(name, rtl ? left - css.zoomed(4) - name.width : left + wide + css.zoomed(4), cy + css.zoomed(3) + f.asc, color)
''')
sub('''        alloc tw := font.measure(f, cps, 0, n)
        alloc tx := cx + floor((cw - tw) / 2)
        if tx < cx {
            tx := cx
        }
        gfx.text(f, cps, 0, n, tx, base, color)
''','''        alloc l := field_line(st, f, cps, 0, n)
        gfx.line(l, max(cx, cx + floor((cw - l.width) / 2)), base, color)
''')
# fields: room and height of a line
sub('''# The room for text in a field: [left, top, width].
proc field_room(st, x, y, w) {
''','''# The room for text in a field: [left, top, width]. In a <textarea> some is
# kept for the bar that scrolls it.
proc field_room(node, x, y, w) {
    alloc st := node.style
''')
sub('''    return [x + left, y + css.get(st, "border-top-width") + lay.lenpx(css.get(st, "padding-top"), w), floor(w - left - right)]
''','''    alloc wide := floor(w - left - right)
    return [x + left, y + css.get(st, "border-top-width") + lay.lenpx(css.get(st, "padding-top"), w), node.tag == "textarea" ? max(1, wide - css.zoomed(15)) : wide]
''')
sub("field_room(st, rect[0]","field_room(node, rect[0]",2)
sub("field_room(node.style, rect[0]","field_room(node, rect[0]")
sub("    return [field_x(node, l, cx, cw, -1) + font.caret(l, min(i, lines[k][1])), y + k * f.line, f.line]","    alloc high := lay.line_of(st)[1]\n    return [field_x(node, l, cx, cw, -1) + font.caret(l, min(i, lines[k][1])), y + k * high, high]")
sub("(has_key(node, \"above\") ? node.above : 0)) / f.line)","(has_key(node, \"above\") ? node.above : 0)) / lay.line_of(st)[1])")
sub('''    if own != false {
        if own[0] > 0 {
            alloc line := own[1]
''','''    if css.wishes.colors != false and st["-edge"] {
        # a control whose edge was only a colour that is not there now
        alloc line := tint(css.color(st, "color"))
        edges([1, 1, 1, 1], [line, line, line, line], ["solid", "solid", "solid", "solid"], x, y, w, h, radii)
    }
    if own != false {
        if own[0] > 0 {
            alloc line := own[1]
''')
sub('''import "controls.omg" as controls
''','''import "controls.omg" as controls
import "../lang/say.omg" as say
import "flat.omg" as flat
''')
open(p,'w').write(X)

p='tools/browser/controls.omg'; X=open(p).read()
sub('''    alloc wide := style == "solid" ? 1 : 2
''','''    alloc wide := css.zoomed(style == "solid" ? 1 : 2)
''')
sub("    return [stands_out(t) or t == \"color\" ? 3 : 2, ","    return [css.zoomed(stands_out(t) or t == \"color\" ? 3 : 2), ")
a=X.index("# What points down in a menu"); b=X.index("# Where the lines of a list are in its box")
X=X[:a]+'''# What points down in a menu, in the middle of the 18 pixels to the right of x.
proc arrow(x, y, color) {
    alloc z := css.zoomed(1.0)
    stroke(x + 5.4 * z, y - 2.5 * z, x + 9.5 * z, y + 1.7 * z, 2 * z, color)
    stroke(x + 8.5 * z, y + 1.7 * z, x + 12.6 * z, y - 2.5 * z, 2 * z, color)
}

# In a theme of high contrast a colour is one of that.
proc ink(usual, name) { return css.wishes.colors == false ? usual : css.wishes.colors[name] }

'''+X[b:]
sub('''            arrow(x + box.w - box.br, y + box.h / 2.0, is_off(node) ? OFF : css.color(st, "color"))
''','''            arrow(css.is_rtl(st) ? x + box.bl : x + box.w - box.br - css.zoomed(18), y + box.h / 2.0, is_off(node) ? ink(OFF, "off") : css.color(st, "color"))
''')
sub("focused ? 0xFF1E90FF : 0xFFCECECE","focused ? ink(0xFF1E90FF, \"mark\") : ink(0xFFCECECE, \"mark\")")
sub('''            alloc ink := on and focused ? WHITE : l.off ? GREY : color
            gfx.text(l.option ? f : lay.bold_of(st), cps, 0, length(cps), floor(at.left + 2 + (l.inside ? lay.STEP_IN : 0)), y0 + f.asc, ink)
''','''            alloc c := on and (focused or css.wishes.colors != false) ? ink(WHITE, "on_mark") : l.off ? ink(GREY, "off") : color
            alloc rtl := css.is_rtl(st)
            alloc words := font.line_of(l.option ? f : lay.bold_of(st), cps, 0, length(cps), rtl ? font.FROM_RIGHT : font.FROM_LEFT)
            alloc in_by := css.zoomed(2) + (l.inside ? css.zoomed(lay.STEP_IN) : 0)
            gfx.line(words, rtl ? floor(at.right - in_by - words.width) : floor(at.left + in_by), y0 + f.asc, c)
''')
sub('''    alloc color := css.get(st, "accent-color") == "auto" ? BLUE : css.color(st, "accent-color")
''','''    alloc color := css.wishes.colors != false or css.get(st, "accent-color") == "auto" ? ink(BLUE, "accent") : css.color(st, "accent-color")
    alloc z := css.zoomed(1.0)
''')
sub('''        if focused {
            gfx.round_rect(x - 2, y - 2, s + 4, s + 4, t == "radio" ? s // 2 + 2 : 3, 1, color)
        }
''','')
sub('''        alloc off := is_off(node)
        color := off ? OFF : color
        bar(at, y + (h - 8) // 2, floor(wide), 8, (8 + (wide - 16) * part) / max(16, wide), [color, PALE, off ? OFF : darker(color), RIM])
        disc(at + 8 + (wide - 16) * part, y + h / 2.0, 8, color)
''','''        alloc off := is_off(node)
        color := off ? ink(OFF, "off") : color
        alloc thick := floor(8 * z)
        alloc end := 16 * z
        if css.is_rtl(st) {
            part := 1 - part
        }
        alloc filled := (end / 2 + (wide - end) * part) / max(end, wide)
        alloc colors := [color, ink(PALE, "canvas"), off ? color : darker(color), ink(RIM, "text")]
        if css.is_rtl(st) {
            colors := [colors[1], colors[0], colors[3], colors[2]]
        }
        bar(at, y + (h - thick) // 2, floor(wide), thick, filled, colors)
        disc(at + end / 2 + (wide - end) * part, y + h / 2.0, end / 2, color)
''')
open(p,'w').write(X)
