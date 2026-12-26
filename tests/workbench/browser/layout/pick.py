import json,re
D='/tmp/w/geo/mk/'; out=[]; seen={}
# those that show the most of each list, and nothing of which there is a lot already
pool=[c for r in range(60) for s in (5,6,7,8,9,10,11) for c in json.load(open(D+f'good{s}.json'))[r:r+1]]
for c in pool:
    if len(c)>1100 or len(out)==42: continue
    feats=set(re.findall(r'position:fixed|sticky;\w+|transform:\w+|border-radius|opacity|display:[\w-]+|overflow:[\w ]+|z-index:-?\d',c)); new=[f for f in feats if seen.get(f,0)<16]
    if len(new)<4: continue
    for f in feats: seen[f]=seen.get(f,0)+1
    out.append(c)
print(len(out),seen)
open('/tmp/w/psl/tests/browser/shown/rolled.html','w').write(open(D+'shown-head.html').read()+''.join('<section>'+c+'</section>\n' for c in out)+open(D+'shown-tail.html').read())
