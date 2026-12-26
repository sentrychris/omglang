import json,urllib.request,urllib.parse,os,re
from concurrent.futures import ThreadPoolExecutor
S=json.load(open('/tmp/roms/hhgb/all.json')); O='/tmp/roms/hbgb'
def one(e):
    f=[x for x in e['files'] if x.get('playable') and re.search(r'\.gbc?$',x['filename'],re.I)]
    f=([x for x in f if x.get('default')] or f)[:1]
    if not f: return 'no file'
    o=f"{O}/{e['slug']}.gb"
    if os.path.exists(o): return 'have'
    u=f"https://hh3.gbdev.io/static/{e['basepath']}/entries/{e['slug']}/{urllib.parse.quote(f[0]['filename'])}"
    try:
        d=urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'curl/8'}),timeout=60).read()
    except Exception as x: return str(x)[:40]
    if len(d)<0x8000 or len(d)>8<<20: return 'size'
    open(o,'wb').write(d); return 'ok'
import collections
with ThreadPoolExecutor(8) as ex: print(collections.Counter(ex.map(one,S.values())))
