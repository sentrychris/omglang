import json,re,random
J=lambda x: json.dumps(x,ensure_ascii=False)
out=['''# Texts of style sheets, and what scripts are told of them by Chromium. A line is
# [kind, question, answer], see texts.js: "set" sets a property of element.style and
# reads it again, "series" sets several and asks for cssText, "style" gives the text of
# all of them, "selector" that of a rule, "rule" is given to insertRule(), "sheet" is a
# whole sheet, answered with cssText of its rules. false: it is an error.
''','# one property each']
out+=open('/tmp/w/sty/set.lines').read().strip().split('\n')
out+=['','# what element.style and rules make of two and more']
s=open('/tmp/w/sty/r/ord.html').read()
for v in json.loads('['+re.search(r'for\(const v of \[(.*?)\]\)\{',s,re.S).group(1)+']'): out.append(J(["style",v]))
out+=['','# selectors']
seen=set()
for f in ('sel','sel2'):
    for l in open(f'/tmp/w/sty/r/{f}.txt'):
        l=l.rstrip('\n')
        if l.strip() and l not in seen: seen.add(l); out.append(J(["selector",l]))
out+=['','# rules']
for l in open('/tmp/w/sty/r/ins.txt'):
    l=l.rstrip('\n')
    if l.strip(): out.append(J(["rule",l]))
out+=['','# sheets']
t=open('/tmp/w/sty/r/cutq.txt').read()
qs=[]
try: qs=json.loads(t)
except Exception as e:
    print('cutq',e)
s=open('/tmp/w/sty/r/imp.html').read()
qs+=json.loads('['+re.search(r'for\(const v of \[(.*?)\]\)\{',s,re.S).group(1)+']')
for q in qs: out.append(J(["sheet",q]))
open('/tmp/w/psl/tests/browser/texts.txt','w').write('\n'.join(out)+'\n')
