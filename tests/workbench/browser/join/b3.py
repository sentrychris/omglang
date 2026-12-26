import re
p='tools/browser/browser.omg'; X=open(p).read()
def sub(a,b,n=1):
    global X
    c=X.count(a)
    if c!=n: print("COUNT",c,repr(a[:90]))
    X=X.replace(a,b)
m=re.search(r'^proc count_click\(.*?^}\n\n?',X,re.S|re.M); X=X[:m.start()]+X[m.end():]
sub("alloc clicks := 0\n","")
sub("alloc click_was := [0, 0, 0]","alloc click_was := [0, 0]")
sub("return (clicks - 1) % 3 + 1","return (mouse.clicks() - 1) % 3 + 1")
sub("alloc dx := x - click_was[1]\n        alloc dy := y - click_was[2]","alloc dx := x - click_was[0]\n        alloc dy := y - click_was[1]")
sub("click_was[1] + sx","click_was[0] + sx")
sub("        click_was[0] := time_ms()\n","        mouse.in_time()\n")
sub("list_pop(waiting, 0) : window_poll(win)","list_pop(waiting, 0) : win.poll()")
sub('''    does.run()
    dirty := true
    if rules_of(node).fixed {''','''    does.run()
    if node.value != text {
        node.by_user := true              # (what is too long counts only then)
        fields_due := true
    }
    dirty := true
    if rules_of(node).fixed {''')
open(p,'w').write(X)
p='tools/browser/mouse.omg'; X=open(p).read()
sub('import "dom.omg" as dom\n','import "css.omg" as css\nimport "dom.omg" as dom\n')
open(p,'w').write(X)
p='tools/browser/forms.omg'; X=open(p).read()
sub('typed: has_key(node, "typed") and node.typed','typed: has_key(node, "by_user")')
sub('"neither", "typed", "files"]','"neither", "typed", "by_user", "anchor", "slide", "files"]')
open(p,'w').write(X)
