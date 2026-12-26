# builds a browser that checks after each repaint without a new layout that a new layout would draw the same
rm -rf /tmp/w/dbg; mkdir -p /tmp/w/dbg; tar -C /tmp/w/psl --exclude=.git --exclude=node_modules --exclude=tests --exclude=docs -cf - . | tar -C /tmp/w/dbg -xf -; cd /tmp/w/dbg
python3 - <<'P'
p='tools/browser/browser.omg'; s=open(p).read()
s=s.replace('''    } elif much == 1 {
        repaint()
''','''    } elif much == 1 {
        repaint()
        alloc one := paint.dump()
        if js_on == false or true {
            css.style_tree(doc, view_w(), view_h())
            style_fresh := true
            reflow()
            style_fresh := false
            alloc two := paint.dump()
            if one != two {
                emit "DIFFERS"
                for i in 0..u.min(length(one), length(two)) {
                    if one[i] != two[i] {
                        emit "  in place: " + one[i]
                        emit "  anew:     " + two[i]
                    }
                }
            } else {
                emit "CHECKED"
            }
        }
''',1); open(p,'w').write(s)
p='tools/browser/paint.omg'; s=open(p).read()
s+='''
proc dump() { return [flat(o) for o in main] }

proc flat(o) { return type_of(o) == 5 ? "[" + u.join([flat(p) for p in o], ",") + "]" : (type_of(o) == 6 ? "D" : "" + o) }
'''; open(p,'w').write(s)
P
bin/omg --build tools/browser/browser.omg /tmp/w/dbg/browser | tail -1
