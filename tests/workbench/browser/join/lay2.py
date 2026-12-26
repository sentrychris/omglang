import re
p='tools/browser/layout.omg'; X=open(p).read()
mine=open('/tmp/w/j3/lay.mine').read(); th=open('/tmp/w/j3/lay.theirs').read()
def fn(src,name):
    i=src.index(f'proc {name}('); return src[i:src.index('\n}\n',i)+3]
f=fn(mine,'text_items')
def r(a,b,n=1):
    global f
    assert f.count(a)>=1,a[:80]
    f=f.replace(a,b,n)
r('''    alloc cps := []
    alloc n := length(raw)
''','''    alloc cps := []
    k.cps := cps
    if has_key(k, "jumps") {
        dict_delete(k, "jumps")
    }
    alloc shift := 0               # how far a character of `cps` is behind its place in `raw`
    alloc begins := none           # where words begin that have no spaces between them
    alloc n := length(raw)
''')
r('''    alloc sp := font.advance(f, 32) + ls
''','''    if ls != 0 and font.needs_line(raw, 0, n) {
        # letters that join, and marks, are not pulled apart
        ls := 0
        k.tight := true
    }
    alloc sp := font.advance(f, 32) + ls
''')
r('''                if newline and ws == "pre-line" {
                    append(out, [I_BR, k])''','''                if newline and ws == "pre-line" {
                    append(cps, 10)              # not for a line: who copies the text needs it
                    append(out, [I_BR, k])''')
r('''                if c == 10 {
                    append(out, [I_BR, k])
                    col := 0''','''                if c == 10 {
                    if i - 1 - length(cps) != shift {
                        shift := jump(k, length(cps), i - 1)
                    }
                    append(cps, 10)
                    append(out, [I_BR, k])
                    col := 0''')
r('''                    alloc from := length(cps)
                    alloc t := 0''','''                    alloc from := length(cps)
                    if i - 1 - from != shift {
                        shift := jump(k, from, i - 1)
                    }
                    alloc t := 0''')
r('''                } elif c == 32 {
                    append(cps, 32)''','''                } elif c == 32 {
                    if i - 1 - length(cps) != shift {
                        shift := jump(k, length(cps), i - 1)
                    }
                    append(cps, 32)''')
r('''        alloc odd := every
        loop i < n {''','''        alloc odd := every
        alloc special := false     # has it characters that font.advance() does not do justice to?
        if i - start != shift {
            shift := jump(k, start, i)
        }
        loop i < n {''')
r('append(out, [I_TEXT, k, start, length(cps), w, nb, anywhere])\n                    start','append(out, word(k, f, start, w, nb, anywhere, special))\n                    start')
r('''                    odd := odd or i < n and not is_letter(raw[i])
                }
                continue''','''                    odd := odd or i < n and not is_letter(raw[i])
                }
                shift := jump(k, length(cps), i)
                continue''')
r('''            append(cps, c)
            w := w + font''','''            if c >= 0x300 and font.is_special(c) {
                special := true
                if g_turns == false and font.may_turn(c) {
                    g_turns := true
                }
                alloc syllable := false
                if nb == false and unicode.without_spaces(c) {
                    # (Thai, Lao, Khmer and Burmese: a word that is too long for a line may be cut)
                    anywhere := max(anywhere, 1)
                    if begins == none {
                        begins := words.places(raw, 0, n, true)
                    }
                    syllable := has_key(begins, i - 1)
                }
                if length(cps) > start and (syllable or length(cps) - start >= LONGEST) {
                    append(out, word(k, f, start, w, nb, anywhere, true))
                    if syllable {
                        append(out, [I_WBR])
                    }
                    start := length(cps)
                    w := 0
                }
            }
            append(cps, c)
            w := w + font''')
r('            append(out, [I_TEXT, k, start, length(cps), w, nb, anywhere])\n','            append(out, word(k, f, start, w, nb, anywhere, special))\n')
r('    k.cps := cps\n    k.tid','    k.tid')
i=X.index('proc text_items('); j=X.index('\n}\n',i)+3
X=X[:i]+f+X[j:]
# word()
i=X.index('proc word(k, f, start'); j=X.index('\n}\n',i)+3
X=X[:i]+'''proc word(k, f, start, w, nb, anywhere, special) {
    alloc end := length(k.cps)
    return special ? shaped(k, f, start, end, nb, anywhere) : [I_TEXT, k, start, end, w, nb, anywhere]
}

# The same for any part of a box, whose letters are not just put in a row.
proc shaped(k, f, from, to, nb, anywhere) {
    alloc rtl := font.from_right(k.cps, from, to, font.FROM_LEFT)
    alloc l := run_of(f, k.cps, from, to, rtl)
    return [I_TEXT, k, from, to, l.width, nb, anywhere, l, rtl]
}
'''+X[j:]
a='''                        alloc w := (cut == from2 + 1 ? font.advance(f, own[from2]) : font.measure(f, own, from2, cut)) + ls * (cut - from2)
                        append(out, [I_TEXT, it[1], from2, cut, w, it[5], it[6]])
'''
assert a in X
X=X.replace(a,'''                        if length(it) > 7 {
                            append(out, shaped(it[1], f, from2, cut, it[5], it[6]))
                        } else {
                            alloc w := (cut == from2 + 1 ? font.advance(f, own[from2]) : font.measure(f, own, from2, cut)) + ls * (cut - from2)
                            append(out, [I_TEXT, it[1], from2, cut, w, it[5], it[6]])
                        }
''')
open(p,'w').write(X)
