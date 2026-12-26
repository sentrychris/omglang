import json,urllib.request,concurrent.futures as cf,hashlib,time
urls=json.load(open('urls.json'))
def g(u):
    t=time.time()
    try: b=urllib.request.urlopen(u,timeout=20).read()
    except Exception as e: return u,None,str(e)
    open('crl/'+hashlib.sha256(u.encode()).hexdigest()[:16],'wb').write(b); return u,len(b),time.time()-t
with cf.ThreadPoolExecutor(12) as ex: r=list(ex.map(g,urls))
bad=[x for x in r if x[1] is None]; ok=sorted(x[1] for x in r if x[1])
print(len(ok),'ok',len(bad),'bad',bad[:5]); print('sizes min/median/90%/max',ok[0],ok[len(ok)//2],ok[int(len(ok)*.9)],ok[-1])
for u,n,t in sorted((x for x in r if x[1]),key=lambda x:-x[1])[:12]: print(n,round(t,2),u)
json.dump(r,open('fetched.json','w'))
