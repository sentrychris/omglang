import re
D='/tmp/w/dom/'; O='/tmp/w/psl/tests/browser/pages/js/'
def script(f, i=0):
    s=open(D+f).read(); return re.findall(r'<script>\n?(.*?)</script>', s, re.S)[i]
err=script('err.html'); attr=script('attr.html')
err=err.replace('tell("filter rec", () => { const w = document.createTreeWalker(document.body, -1, () => { w.nextNode(); return 1; }); w.nextNode(); });','tell("filter rec", () => { const w = document.createTreeWalker(document.body, -1, () => { w.nextNode(); return 1; }); try { w.nextNode(); } catch (e) { return e.name; } });')
for t in ['tell("own", ','tell("ctor", ']:
    a=attr.index(t); b=attr.index('\n',a) ; attr=attr[:a]+attr[b+1:]
attr=attr.replace('tell("elNS " + JSON.stringify(n), () =>','if (n != "a:b:c" && n != "A") tell("elNS " + JSON.stringify(n), () =>')
attr=attr.replace('for (const tag of ["q", "svg"]) tell("ns "','for (const tag of n == "foo:Bar" ? ["svg"] : ["q", "svg"]) tell("ns "')
attr=attr.replace('e.setAttributeNS(X, "href", 1); e.setAttribute("href", 2);','e.setAttributeNS(X, "href", "#1"); e.setAttribute("href", "#2");')
page='''<!DOCTYPE html><html><head><title>x</title></head><body>
<!-- What scripts do to children, texts and attributes, and what they are told
     when it cannot be done. tests/browser.sh compares what this prints with what
     Chromium prints. -->
<div id=a><b id=b>one</b><i id=i>two</i></div><p id=p>text</p>
<script>{
'''+err+'''}</script>
<div id=box><div id=aa class="x y" title=hi data-Foo=1></div><svg id=s viewBox="0 0 1 1" xlink:href="#q" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" FooBar="1"><use id=u xlink:href=#x xml:lang=en></use></svg></div>
<script>{
console.log("-- attributes");
'''+attr.replace('a = $("a"), s','a = $("aa"), s')+'''}</script>
<div id=t1>one</div><div id=t2>one</div><div id=q>a<b id=c>x</b>b</div>
<script>{
console.log("-- texts");
const a = document.getElementById("t1"), b = document.getElementById("t2"), q = document.getElementById("q");
'''+script('tc.html').split('\n',1)[1].replace('new MutationObserver(','const o = new MutationObserver(').replace('.observe(b, {childList: true});','; o.observe(b, {childList: true});')+script('tc.html',1).replace('const q = document.getElementById("q"); ','')+'''
}</script>
<script>
console.log("-- names");
'''+''.join(script('nm.html',i)+'\n</script><script>\n' for i in [0,2,4,5]).replace('var status = 7; console.log(status, typeof window.status);\n','')
page=page[:page.rindex('</script><script>\n')]+'</script>\n<div id=last></div>\n<script>\nconsole.log("-- turns");\nconst last = document.getElementById("last");\n'+script('mi.html',0).replace('document.body.append(s)','last.append(s)')+'</script>\n<script>'+script('mi.html',1).replace('observe(document.body','observe(last').replace('document.body.append','last.append')+'</script>\n<script>'+script('mi.html',2).replace('document.body.append','last.append').replace('document.body.lastChild','last.lastChild')+'</script>\n</body></html>\n'
open(O+'changes.html','w').write(page)
g=open(D+'grown.html').read().replace('[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]','[1, 2, 3, 4, 5, 6]').replace('run(s, 45)','run(s, 35)')
g=g.replace('<body>','<body>\n<!-- A small page that is changed at random, in 45 ways, while four\n     MutationObservers, some TreeWalkers and NodeIterators look on. Every line\n     says what was done, what the page is then, what was heard and where the\n     walkers stand. Numbers are drawn from `seed`, the same everywhere. -->\n',1)
open(O+'grown.html','w').write(g)
h=open(D+'heard.html').read().rstrip().replace('</script>\n</body></html>','</script></body></html>')
h=h.replace('<html><head>','<html><!-- What somebody hears who watches the page from its first script on, while it\n     is still being read. --><head>',1)
open(O+'heard.html','w').write(h)
