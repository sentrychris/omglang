p='tools/browser/dom.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:90]))
    X=X.replace(a,b)
sub('''    alloc r := HOST["rect"](node)
    if r == false {
        return [0, 0, 0, 0]
    }
    return r
}
''','''    alloc r := known_rect(node)
    return r == false ? [0, 0, 0, 0] : r
}

# The same, but false when it is not on the page. The browser counts in pixels
# of the screen, scripts in those of the page: with css.zoomed() they differ.
proc known_rect(node) {
    alloc r := has_key(HOST, "rect") ? HOST["rect"](node) : false
    alloc z := css.zoomed(1.0)
    if r == false or z == 1.0 {
        return r
    }
    alloc out := [v / z for v in r[:8]]
    if length(r) > 8 {
        alloc into := r[8]
        if into != false {
            alloc m := into[4]
            alloc box := {**into[5]}
            for side in ["l", "r", "t", "b"] {
                for part in ["p", "b", "m"] {
                    box[part + side] := box[part + side] / z
                }
            }
            box.w := box.w / z
            box.h := box.h / z
            into := [into[0] / z, into[1] / z, into[2] / z, into[3] / z, m == false ? false : [m[0], m[1], m[2], m[3], m[4] / z, m[5] / z], box]
        }
        append(out, into)
        append(out, [[[v / z for v in part] for part in piece] for piece in r[9]])
    }
    return out
}
''')
sub('''            return has_key(HOST, "rect") ? HOST["rect"](at) : false
''','''            return known_rect(at)
''')
sub('''rect: proc(node) { return has_key(HOST, "rect") ? HOST["rect"](node) : false }, layer''','''rect: known_rect, layer''')
sub('''around: name in computed.PLACES or name[:5] == "inset" ? placed_in(node, st, length(inside) > 5 ? inside[5] : false) : false}''','''around: name in computed.PLACES or name[:5] == "inset" ? on_screen(placed_in(node, st, length(inside) > 5 ? inside[5] : false)) : false}''')
sub('''# What a placed element is counted from:''','''# What placed_in() says in pixels of the screen, as computed.omg wants them.
proc on_screen(place) {
    alloc z := css.zoomed(1.0)
    if place == false or z == 1.0 {
        return place
    }
    alloc at := place.at
    return {how: place.how, w: place.w * z, h: place.h * z, at: at == false ? false : {side: at[side] * z for side in at}}
}

# What a placed element is counted from:''')
sub('''    alloc here := place_of(node)
    alloc left := here[0] - edges.ml - from[0]
    alloc top := here[1] - edges.mt - from[1]
    return {how: how, w: from[2], h: from[3], at: {left: left, top: top, right: from[2] - left - here[2] - edges.ml - edges.mr, bottom: from[3] - top - here[3] - edges.mt - edges.mb}}''','''    alloc here := place_of(node)
    alloc z := css.zoomed(1.0)
    alloc [ml, mt, mr, mb] := [edges.ml / z, edges.mt / z, edges.mr / z, edges.mb / z]
    alloc left := here[0] - ml - from[0]
    alloc top := here[1] - mt - from[1]
    return {how: how, w: from[2], h: from[3], at: {left: left, top: top, right: from[2] - left - here[2] - ml - mr, bottom: from[3] - top - here[3] - mt - mb}}''')
open(p,'w').write(X)
p='tools/browser/browser.omg'; X=open(p).read()
sub('''    alloc r := paint.rect_of(root, node)
    if r == false or css.zoomed(1.0) == 1.0 {
        return r
    }
    return [*for_script(r[:8]), r[8] == false ? false : in_script_units(r[8]), [[p[0], for_script(p[1])] for p in r[9]]]
}
''','''    return paint.rect_of(root, node)        # (known_rect() in dom.omg counts out the zoom)
}
''')
sub('''    return r == false ? false : paint.rolled(node, r[8])
''','''    return r == false ? false : for_script(paint.rolled(node, r[8]))
''')
sub("    if paint.roll_to(node, across, down) {","    if paint.roll_to(node, floor(css.zoomed(across)), floor(css.zoomed(down))) {")
sub('''proc js_focus(node, roll) {
    if node == false {
        set_focus(false)
        return true
    }
    by_key := keys_last
    set_focus(node)
    }
    return true
}
''','''proc js_focus(node) {
    if node == false {
        set_focus(false)
        return true
    }
    by_key := keys_last
    set_focus(node)
    return true
}
''')
open(p,'w').write(X)
