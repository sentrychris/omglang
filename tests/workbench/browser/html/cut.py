# cut.py OUT FILE...: .dat files of html5lib as one JSON list of {d, f, x, s}: text, context, expected tree, scripting
import json,sys
out=[]
for f in sys.argv[2:]:
    t=open(f,encoding='utf-8',errors='surrogatepass',newline='').read()
    parts=('\n'+t).split('\n#data\n')[1:]
    for p in parts:
        cur='data'; sec={'data':[]}
        for line in p.split('\n'):
            if line in('#errors','#new-errors','#document','#document-fragment','#script-on','#script-off'):
                cur=line[1:]; sec[cur]=[]
            else: sec[cur].append(line)
        doc=sec['document']
        while doc and doc[-1]=='': doc.pop()
        out.append({'d':'\n'.join(sec['data']),'f':(sec.get('document-fragment') or [''])[0],'x':'\n'.join(doc),'s':0 if 'script-off' in sec else (1 if 'script-on' in sec else 2),'n':f.split('/')[-1]})
json.dump(out,open(sys.argv[1],'w'),ensure_ascii=False)
print(len(out))
