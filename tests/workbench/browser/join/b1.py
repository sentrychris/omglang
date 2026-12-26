import re
p='tools/browser/browser.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:90]))
    X=X.replace(a,b)
def fn(name,new):
    global X
    m=re.search(r'^proc '+name+r'\(.*?^}\n',X,re.S|re.M)
    if not m: print("NO",name); return
    X=X[:m.start()]+new+X[m.end():]
sub('''proc is_off(node) {
    return has_key(node, "off") and node.off
}

''','')
fn('style_focus','')
fn('settle_focus','')
sub('''                style_focus(old, focus)
''','''                focus_shows(focus)
''')
sub('''        style_focus(old, node)
''','''        focus_shows(node)
''')
sub('''        focus_shows(false)
        if old != false {
            reach_from := old
''','''        if old != false {
            reach_from := old
''')
sub('''    in_state("focus-visible", on[:1])
''','''    in_state("focus-visible", node != false and (by_key or is_text_field(node)) ? on[:1] : [])
''')
fn('click_by_key','''proc click_by_key(node) {
    if is_off(node) {
        return true
    }
    if js_on {
        # what it does is up to the scripts and then to dom.omg, as when the
        # mouse clicks on it
        by_hand := true
        js_do(proc() { return dom.click_on(node, true, false) })
        by_hand := false
        return true
    }
    if lay.input_type(node) == "select" {
        return true
    }
    return activate(node)
}
''')
fn('can_pick','')
# headings
sub('''append(opts, {t: 1, tag: "option", attrs: {label: h.name}, kids: [], deep: deep, level: h.level, goes: h.node})''','''append(opts, {label: h.name, option: true, off: false, inside: false, at: i, deep: deep, level: h.level, goes: h.node})''')
X=X.replace("name: lay.option_label(o)","name: line_label(o)").replace("name: lay.option_label(popup[4][popup[6]])","name: line_label(popup[4][popup[6]])")
sub("alloc opts := lay.options_of(node, [])","alloc opts := menus.lines_of(node)")
X=X.replace("alloc opts := lay.options_of(node, [])","alloc opts := menus.lines_of(node)")
X=re.sub(r'paint\.places_of\(root, ','places_of(',X)
sub('''# Which of its lines a <select> shows.
''','''# Where an element is on the page, see places_of() in paint.omg.
proc places_of(node) {
    alloc still := false
    alloc at := node
    loop at != false and not still {
        still := has_key(at, "style") and css.get(at.style, "position") == "fixed"
        at := dom.shown_in(at)
    }
    return paint.places_of(root, node, still)
}

# Which of its lines a <select> shows.
''')
open(p,'w').write(X)
