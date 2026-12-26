# which page of a random series breaks the layout: each alone
import json,subprocess,sys
name=sys.argv[1]; pre=open(f'/tmp/w/inn/r{name}.html').read(); pre=pre[:pre.index('<div id=d>')]
from concurrent.futures import ThreadPoolExecutor
cases=[json.loads(l.split(' ',1)[1]) for l in open(f'/tmp/w/inn/r{name}.a') if l[:1].isdigit()]
def bad(ih):
    i,h=ih
    f=f'/tmp/w/inn/one{name}{i%4}.html'
    open(f,'w').write(pre+'<div id=d></div><script>d.innerHTML='+json.dumps(h).replace('</','<\\/')+';console.log("H",d.offsetHeight)</script>')
    try: o=subprocess.run(['/tmp/w/svg/browser','--dump','--console','--wait','100',f],capture_output=True,text=True,timeout=10).stdout
    except subprocess.TimeoutExpired: return i,'slow',h
    return i,('KeyError' in o and o[o.index('KeyError'):][:60]) or ('no H' if 'H ' not in o else ''),h
def part(k): return [bad(x) for x in enumerate(cases) if x[0]%4==k]
with ThreadPoolExecutor(4) as ex: res=[r for p in ex.map(part,range(4)) for r in p]
res=[r for r in res if r[1]]; res.sort(key=lambda r:len(r[2])); print(len(res),'of',len(cases))
for r in res[:4]: print(r)
