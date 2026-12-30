import configparser,json
n={}
for a,b in zip(open('inc.json'),open('inc.out')):
    s=json.loads(a); o=json.loads(b)
    p=configparser.RawConfigParser(strict=False,default_section='\0',empty_lines_in_values=False,comment_prefixes=('#',';')); p.optionxform=str
    try:
        p.read_string('[TOP]\n'+s); r={x:dict(p.items(x)) for x in p.sections()}
        top=r.pop('TOP'); 
        w={**top,**r}
    except (configparser.Error,ValueError) as e: w='E'
    def uq(v): return v[1:-1] if len(v)>1 and v[0] in '"\'' and v[-1]==v[0] and v[0] not in v[1:-1] else v
    if w!='E': w={uq(k):({uq(a):uq(b) for a,b in v.items()} if isinstance(v,dict) else uq(v)) for k,v in w.items()}
    k='same' if w==o else 'E/ok' if w=='E' else 'ok/E' if o=='E' else 'diff'
    n[k]=n.get(k,0)+1
    if k!='same' and n[k]<=6: print(k,repr(s),'OMG',o,'PY',w)
print(n)
