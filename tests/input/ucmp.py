import sys,json,re,collections
from urllib.parse import quote,unquote_to_bytes
from collections import Counter
c=Counter(); ex={}
def note(k,*a): c[k]+=1; ex.setdefault(k,[]).append(a)
def ref(s):
    m=re.match(r'^(?:([A-Za-z][A-Za-z0-9+.\-]*):)?(?://([^/?#]*))?([^?#]*)(?:\?([^#]*))?(?:#(.*))?$',s,re.S)
    sch,auth,path,q,f=m.groups()
    d=dict(scheme=(sch or '').lower(),userinfo='',host='',port=None,path=path,query=q or '',fragment=f or '')
    if auth is not None:
        u,at,hp=auth.rpartition('@'); d['userinfo']=u
        m=re.fullmatch(r'(\[[^\]]*\]|[^:\[][^:]*|)(?::(\d*))?',hp,re.A)
        if not m: return None
        d['host']=m[1]; d['port']=int(m[2]) if m[2] else None
        if d['port'] is not None and d['port']>65535: return None
    return d,auth
def pairs(s):
    if s.startswith('?'): s=s[1:]
    o=[]
    for p in s.split('&'):
        if p=='': continue
        k,e,v=p.partition('=')
        for x in (k,v):
            if re.search(r'%(?![0-9A-Fa-f]{2})',x): return None
        o.append([unquote_to_bytes(x.replace('+',' ')).decode('utf-8','replace') for x in (k,v)])
    return o
for l,o in zip(open(sys.argv[1]),open(sys.argv[2])):
    s=json.loads(l); a,b,back,p,enc,ok,bq=json.loads(o)
    r=ref(s)
    if r is None:
        if not isinstance(a,str): note('accepts',s,a)
    elif isinstance(a,str): note('refuses',s,a,r)
    else:
        if a!=r[0]: note('differs',s,a,r[0])
        if a!=back and not (a['path'].startswith('//') and back['path']=='/.'+a['path'] and dict(a,path='')==dict(back,path='')) and a['query'][:1]!='?' and a['fragment'][:1]!='#': note('format changes the meaning',s,b,a,back)
        elif b!=s: note('format gives another text, same meaning',s,b)
    q=pairs(s)
    if (q is None)!=isinstance(p,str) or q is not None and q!=p: note('query',s,p,q)
    if enc!=quote(s,safe='-._~') or not ok: note('encode',s,enc)
    if q is not None and pairs(bq)!=q: note('build_query',s,bq,q)
for k,n in c.most_common():
    print(n,k)
    for e in sorted(ex[k],key=lambda e:len(e[0]))[:9]: print('    ',*e)
