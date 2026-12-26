import re
p='tools/browser/browser.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:90]))
    X=X.replace(a,b)
sub('''            return true
        }
        if aimed == false {
            take_autofocus(false)
        }
    }
    return false
}
''','''            return true
        }
    }
    return false
}
''')
sub('''    # the keyboard goes there too, or at least on from there
    alloc node := by_id(doc, name)
    if node != false {
        uid_of(node)
        if reach.can_have(node, false) {
            by_key := keys_last
            set_focus(node)
        } else {
            set_focus(false)
        }
        reach_from := node
    }
    return true
}

# Whether the page''','''    return true
}

# Whether the page''')
sub('''    if node != false {
        return show(node, "nearest", "start")
    }
''','''    if node != false {
        alloc there := show(node, "nearest", "start")
        # the keyboard goes there too, or at least on from there
        uid_of(node)
        if reach.can_have(node, false) {
            by_key := keys_last
            set_focus(node)
        } else {
            set_focus(false)
        }
        reach_from := node
        return there
    }
''')
sub("    css.set_focus([], false)\n","")
sub("asking.handle(ev, W, BAR, edit)","asking.handle(ev, W, BAR, paste_text)")
sub('set_status("Loading " + url.to_string(p))','set_status(say.fill("Loading {1}", [url.to_string(p)]))')
sub("if t != \"radio\" or is_checked(node) == false {","if t != \"radio\" or forms.is_checked(node) == false {")
sub('''        if t == "checkbox" or t == "radio" {
            submit(node)
            return true
        }''','''        if t == "checkbox" or t == "radio" {
            send_from(node)
            return true
        }''')
sub("paint.node_at(root, x, y)","paint.node_at(root, x, y, r[4] ? 0 : sx, r[4] ? 0 : sy)")
sub("paint.node_at(root, x + sx, y - BAR + sy)","paint.node_at(root, x + sx, y - BAR + sy, sx, sy)",2)
sub('''    if (held & 2) != 0''','''    if (held & 2) != 0''',X.count("    if (held & 2) != 0"))
sub('''proc redraw() {
    js_refresh()
''','''proc redraw() {
    settle_states()
''')
sub('''    uid_of(node)
    js_refresh()
    return reveal_places''','''    uid_of(node)
    settle_states()
    js_refresh()
    return reveal_places''')
# where the page is told of a click
sub('''    count_click(x, y)
''','')
sub('''    blink_at := time_ms()
    if button == 2 {
        press := under(x, y)
    }
''','''    blink_at := time_ms()
    mouse.count(x, y, button)
    click_was := [x, y]
    if button == 2 {
        press := under(x, y)
    }
''')
open(p,'w').write(X)
p='tools/browser/mouse.omg'; X=open(p).read()
sub('''# A button went down. False when the page does not want what the browser does then.
proc pressed(node, x, y, button) {
    alloc now := time_ms()
''','''# A button went down: how often is that in a row? Before pressed(), and also
# when the page does not hear of it.
proc count(x, y, button) {
    alloc now := time_ms()
''')
sub('''time_ms()
    alloc near := x - row.x < 5 and row.x - x < 5 and y - row.y < 5 and row.y - y < 5
    row := {count: near and button == row.by and now - row.at < 500 ? row.count + 1 : 1, at: now, x: x, y: y, by: button}
''','''time_ms()
    alloc near := x - row.x < 5 and row.x - x < 5 and y - row.y < 5 and row.y - y < 5
    row := {count: near and button == row.by and now - row.at < 500 ? row.count + 1 : 1, at: now, x: x, y: y, by: button}
    return row.count
}
proc clicks() { return row.count }
# The next one counts as in time, however long it has been.
proc in_time() {
    row.at := time_ms()
    return true
}

# A button went down. False when the page does not want what the browser does then.
proc pressed(node, x, y, button) {
''')
sub('''    alloc px := x * 1.0
    alloc py := (y - v.top) * 1.0
''','''    # pages count in their own pixels, which the user may have made larger
    alloc z := css.zoomed(1.0)
    alloc px := x / z
    alloc py := (y - v.top) / z
''')
sub("screenY: y * 1.0,","screenY: y / z,")
sub("movementX: (x - last[0]) * 1.0, movementY: (y - last[1]) * 1.0","movementX: (x - last[0]) / z, movementY: (y - last[1]) / z")
open(p,'w').write(X)
p='tools/browser/asking.omg'; X=open(p).read()
sub('''else "". `edit` is what a key does to a
# text, see browser.omg.
proc handle(ev, W, top, edit) {''','''else "". `paste` gives
# the text of the clipboard.
proc handle(ev, W, top, paste) {''')
sub('key(ev[1], ev[2], edit) : ""','key(ev[1], ev[2], paste) : ""')
sub("proc key(name, held, edit) {","proc key(name, held, paste) {")
sub("alloc r := edit(texts[on], caret, name, held)","alloc r := edit(texts[on], caret, name, held, paste)")
X+='''
# What a key does to a text with the caret before character `caret`: [the text,
# the caret] after that, or false when it does nothing.
proc edit(cps, caret, name, held, paste) {
    alloc n := length(cps)
    caret := u.min(caret, n)
    if name == "left" or name == "right" {
        return [cps, name == "left" ? u.max(0, caret - 1) : u.min(n, caret + 1)]
    }
    if name == "home" or name == "end" {
        return [cps, name == "home" ? 0 : n]
    }
    if name == "backspace" {
        return caret == 0 ? [cps, caret] : [cps[:caret - 1] + cps[caret:], caret - 1]
    }
    if name == "delete" {
        return [cps[:caret] + cps[u.min(n, caret + 1):], caret]
    }
    alloc put := []
    if (held & 2) != 0 and (name == "v" or name == "V") {
        put := [c for c in utf8.cps(paste()) if c >= 32]
    } elif (held & 6) != 0 {
        return false
    } elif name == "space" {
        put := [32]
    } else {
        put := utf8.cps(name)
        if length(put) != 1 {
            return false
        }
    }
    return [cps[:caret] + put + cps[caret:], caret + length(put)]
}
'''
open(p,'w').write(X)
