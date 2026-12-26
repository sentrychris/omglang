# The table folder-texts.json out of texts/LANG.txt: line N there is the
# N-th text of data/de.po that had no translation when this was written
# (order.json keeps them).
import json,re,os,sys
here=os.path.dirname(os.path.abspath(__file__))
order=os.path.join(here,"texts","order.json")
if not os.path.exists(order):
    s=open(sys.argv[1]+"/tools/lang/data/de.po").read()
    json.dump(re.findall(r'^msgid "(.+)"\nmsgstr ""$',s,re.M),open(order,"w"),ensure_ascii=False,indent=1)
ids=json.load(open(order))
langs="ar de es fr he hi it ja ko nl pl pt ru tr uk vi zh".split()
t={i:{"says":{}} for i in ids}
for l in langs:
    lines=open(os.path.join(here,"texts",l+".txt")).read().split("\n")[:-1]
    assert len(lines)==len(ids),(l,len(lines),len(ids))
    for i,x in zip(ids,lines):
        a=sorted(re.findall(r'\{\d\}',i)); b=sorted(re.findall(r'\{\d\}',x))
        if a!=b: print(l,i,"→",x)
        t[i]["says"][l]=x
json.dump({"about":"The texts of folders of other computers, 2026-12-25. Nobody who speaks these languages has read them.","languages":langs,"texts":t},open(os.path.join(here,"folder-texts.json"),"w"),ensure_ascii=False,indent=1)
print(len(ids),"texts")
