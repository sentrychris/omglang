#!/usr/bin/env python3
"""fill.py REPO: puts the translations of the table (print-texts.json) into tools/lang/data/*.po where they are missing."""
import json,re,sys
repo=sys.argv[1]; table=json.load(open(sys.argv[2]))
q=lambda s: s.replace('\\','\\\\').replace('"','\\"')
for lang in table["languages"]:
    p=f"{repo}/tools/lang/data/{lang}.po"; s=open(p).read(); parts=s.split("\n\n"); n=0
    for i,e in enumerate(parts):
        m=re.search(r'^msgid "(.*)"$',e,re.M)
        if not m or m.group(1) not in table["texts"]: continue
        t=table["texts"][m.group(1)]["says"][lang]
        if 'msgid_plural' in e:
            if not re.search(r'^msgstr\[0\] ""$',e,re.M): continue
            head=e[:e.index("msgstr[0]")]; tail="\n" if e.endswith("\n") else ""
            parts[i]=head+"\n".join(f'msgstr[{k}] "{q(x)}"' for k,x in enumerate(t))+tail
        else:
            if not re.search(r'^msgstr ""$',e,re.M): continue
            parts[i]=re.sub(r'^msgstr ""$',lambda _:f'msgstr "{q(t)}"',e,count=1,flags=re.M)
        n+=1
    open(p,"w").write("\n\n".join(parts)); print(lang,n,end="  ")
print()
