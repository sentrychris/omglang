import json,urllib.request,os,sys,re
from concurrent.futures import ThreadPoolExecutor
B='https://hh3.gbdev.io'
def get(u):
    r=urllib.request.Request(u,headers={'User-Agent':'curl/8'}); return urllib.request.urlopen(r,timeout=60).read()
S={}
def page(a):
    p,t,i=a
    try: return json.loads(get(f'{B}/api/search?platform={p}&typetag={t}&page={i}'))
    except Exception as e: return {'entries':[],'err':str(e)}
jobs=[]
for p in ('GB','GBC'):
    for t in ('game','demo'):
        n=page((p,t,1)).get('page_total',0); jobs+=[(p,t,i) for i in range(1,n+1)]
with ThreadPoolExecutor(8) as ex:
    for r in ex.map(page,jobs):
        for e in r['entries']: S[e['slug']]=e
json.dump(S,open('/tmp/roms/hhgb/all.json','w')); print(len(S))
e=next(iter(S.values())); print(e.get('basepath'),e['files'][:1],e.get('license'),e.get('gameLicense'))
