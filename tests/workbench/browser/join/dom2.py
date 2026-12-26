import re
p='tools/browser/dom.omg'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert a in s, a[:80]
    s=s.replace(a,b,n)
r('''    let_go(node, true)
''','')
i=s.index('# Give a text or a comment other words.'); j=s.index('\n}\n',i)+4; s=s[:i]+s[j:]
i=s.index('proc n_range_fragment(this, args) {\n    alloc frag'); j=s.index('\n}\n',i)+4; s=s[:i]+s[j:]
r('fragment_nodes(to_str(arg(args, 0)), "div", "free")','fragment_nodes(to_str(arg(args, 0)), ranges.element_of(this), "free")')
i=s.index('proc n_create_range(this, args) {'); j=s.index('proc n_zero_rect'); s=s[:i]+s[j:]
i=s.index('proc n_get_selection(this, args) {'); j=s.index('\n}\n',i)+4; s=s[:i]+s[j:]
r('getSelection: [n_get_selection, 0]','getSelection: [ranges.n_get_selection, 0]',9)
r('[n_create_range, 0]','[ranges.n_range_ctor, 0]')
r('execCommand: [n_false, 1]','execCommand: [ranges.n_exec_command, 1], queryCommandSupported: [ranges.n_query_command_supported, 1],\n            queryCommandEnabled: [ranges.n_query_command_supported, 1], caretRangeFromPoint: [ranges.n_caret_range_from_point, 0],\n            caretPositionFromPoint: [ranges.n_caret_position_from_point, 2]')
r('select: [n_nothing, 0], setCustomValidity: [n_set_custom_validity, 1], setSelectionRange: [n_nothing, 2]','select: [ranges.n_select, 0], setCustomValidity: [n_set_custom_validity, 1],\n            setSelectionRange: [ranges.n_set_selection_range, 2], setRangeText: [ranges.n_set_range_text, 1]',2)
r('''        alinkColor: g_doc_alink
    }
''','''        alinkColor: g_doc_alink,
        **ranges.FIELD_G
    }
''')
r('''    FACE_S := {
''','''    FACE_S := {
        **ranges.FIELD_S,
''')
r('''    if node.t == 3 or node.t == 8 {
        set_words(node, s)
''','''    if node.t == 3 or node.t == 8 {
        ranges.words_change(node, 0, length(utf8.cps(node.text)), 0)
        set_words(node, s)
''')
r('''    touched(parent)
    images.moved(parent, nodes)
''','''    ranges.came(parent, at, length(nodes))
    touched(parent)
    images.moved(parent, nodes)
''')
r('split_text: split_text,','split_text: children.split,')
r('is_connected: is_connected,\n        view: view,','is_connected: is_connected, view: view,') if 'is_connected: is_connected,\n        view: view,' in s else None
r('focusable(node) ? move_focus(node, false) : false','focusable(node) ? move_focus(node) : false')
# focus
i=s.index('proc move_focus(node) {'); i=s.index('    FOCUS := node\n',i); j=s.index('    if has_key(HOST, "focus") {',i)
s=s[:i]+'''    FOCUS := false
    if old != false {
        fire(old.nid, "blur", false, false, {relatedTarget: wrap(node)}, "FocusEvent")
        fire(old.nid, "focusout", true, false, {relatedTarget: wrap(node)}, "FocusEvent")
        if FOCUS != false {
            # who listened to that has put it elsewhere
            return true
        }
    }
    if node != false and is_connected(node) {
        FOCUS := node
        fire(node.nid, "focus", false, false, {relatedTarget: wrap(old)}, "FocusEvent")
        fire(node.nid, "focusin", true, false, {relatedTarget: wrap(old)}, "FocusEvent")
    }
'''+s[j:]
r('''        return true
    }
    return has_key(node.attrs, "tabindex") or has_key(node.attrs, "contenteditable")
''','''        return true
    }
    if tag == "summary" {
        alloc around := parent_of(node)
        for k in around == false ? [] : around.kids {
            if k.t == 1 and k.tag == "summary" {
                if around.tag == "details" and k.nid == node.nid {
                    return true
                }
                break
            }
        }
    }
    return u.to_int(u.trim(attr_or(node, "tabindex", "")), "") != "" or u.lower(attr_or(node, "contenteditable", "false")) != "false"
''')
r('''    around.media_queries()
    alloc of_page''','''    around.media_queries()
    # -- what is selected, see ranges.omg
    ranges.begin(for_ranges())
    face_method("Range", "createContextualFragment", n_range_fragment, 1, 0)
    GETS[ranges.C_RANGE - 32] := ranges.RANGE_G
    GETS[ranges.C_SELECTION - 32] := ranges.SELECTION_G
    alloc of_page''')
r('''    alloc nav := around.navigator({''','''    alloc nav := around.navigator(tongues(), {''')
r('''        X["delete_prop"](P["Crypto"], "randomUUID")
    }
''','''        X["delete_prop"](P["Crypto"], "randomUUID")
    }
    if is_secure() {
        around.face("Clipboard", object_proto, {}, {writeText: [ranges.n_write_text, 1], readText: [ranges.n_read_text, 0]})
        alloc clip := around.the("Clipboard")
        open_accessor(P["Navigator"], "clipboard", X["new_native_with"](proc(this, args) { return X["native_data"]() }, "get clipboard", 0, clip), 0)
    }
''')
open(p,'w').write(s)
p='tools/browser/around.omg'; s=open(p).read()
r('proc navigator(says) {','proc navigator(speaks, says) {'); r('new_array(["en-US", "en"])','new_array(speaks)')
open(p,'w').write(s)
p='tools/browser/children.omg'; s=open(p).read()
r('''            if next.text != "" {
                D.words(k, k.text + next.text)
            }
            D.detach(next)
''','''            if next.text != "" {
                ranges.joined(node, next, i + 1, k, length(utf8.cps(k.text)))
                D.words(k, k.text + next.text)
            }
            D.detach(next)
''')
r('''    alloc [node, letters, from, to] := part
    D.words(''','''    alloc [node, letters, from, to] := part
    ranges.words_change(node, from, to - from, length(utf8.cps(new)))
    D.words(''')
i=s.index('    alloc rest := D.text(utf8.encode_range(letters, at'); j=s.index('\n}\n',i)+3
body=s[i:j]
s=s[:i]+'    return D.wrap(split(node, at))\n}\n\n# The second half of a text from character `at` on becomes a text of its own, which is given back.\nproc split(node, at) {\n    alloc letters := utf8.cps(node.text)\n'+body.replace('D.wrap(rest)','rest').replace('''        D.insert(parent, rest, D.sibling(node, 1))
    }
''','''        D.insert(parent, rest, D.sibling(node, 1))
    }
    ranges.was_split(node, at, rest, parent, parent == false ? 0 : D.index(parent, node))
''')+s[j:]
open(p,'w').write(s)
