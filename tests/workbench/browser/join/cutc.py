# cut.py 'HTML' 'CSS' [WIDTH]: smallest piece of HTML that the two browsers lay out differently
import sys,re,subprocess
html,css=sys.argv[1],sys.argv[2]; width=sys.argv[3] if len(sys.argv)>3 else '0'
def run(vs):
    import json
    page='''<!DOCTYPE html><meta charset=utf-8><style>*{margin:0}body{font:10px/12px Liberation Mono;width:600px}img,b.i{width:6px;height:6px}b.i{display:inline-block}</style><body><script>
for(const h of %s){const d=document.createElement('div');d.style.cssText=%s;d.innerHTML=h;document.body.append(d);const y=d.getBoundingClientRect().top;
console.log('@',d.offsetHeight,[...d.querySelectorAll(':not(wbr)')].map(e=>{const r=e.getClientRects().length?e.getBoundingClientRect():0;return r?[Math.round(r.left/6.01),Math.round((r.top-y)/3),Math.round(r.width/6.01),Math.round(r.height/3)].join():'none'}).join(' '));d.remove()}
</script>'''%(json.dumps(vs).replace('</','<\\/'),json.dumps(css+';width:'+width+'px'))
    open('/tmp/w/j3/cut/p.html','w').write(page); out=[]
    ps=[subprocess.Popen(['timeout','40','/tmp/w/jb/'+b,'--profile','none','--console','--dump','--wait','2000','/tmp/w/j3/cut/p.html'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL) for b in ('browser',)]+[subprocess.Popen(['node','/tmp/w/j3/chr.js','file:///tmp/w/j3/cut/p.html'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)]
    for p in ps: out.append([l for l in p.communicate()[0].decode(errors='replace').split('\n') if l.startswith('@')])
    return list(zip(*out))
def parts(h): return re.findall(r'<[^>]*>|&\w+;|.',h,re.S)
def pairs(t):
    st=[];pr={}
    for i,x in enumerate(t):
        if x.startswith('</'):
            if st: pr[st[-1]]=i; st.pop()
        elif x.startswith('<') and not re.match(r'<(br|img|wbr)',x): st.append(i)
    return pr
html=re.sub(r'</i>',lambda m:'</i>',html)
t=parts(html)
# mend the page's odd closing tags
st=[];o=[]
for x in t:
    m=re.match(r'<(\w+)',x)
    if m and m[1] not in('br','img','wbr'): st.append(m[1])
    if x.startswith('</'):
        if not st: continue
        x='</%s>'%st.pop()
    o.append(x)
t=o+['</%s>'%s for s in st[::-1]]
r=run([''.join(t)]); print(r[0][0]==r[0][1])
if r[0][0]==r[0][1]: sys.exit()
while 1:
    pr=pairs(t); vs=[]
    n=len(t)
    for size in (n//2,n//4,n//8,4,2,1):
        if size<1: continue
        for a in range(0,n,max(1,size//2)):
            cut=set(range(a,min(n,a+size)))
            for i,j in pr.items():
                if (i in cut)!=(j in cut): cut|={i,j}
            v=[x for k,x in enumerate(t) if k not in cut]
            if v not in vs and len(v)<n: vs.append(v)
    vs=vs[:160]
    if not vs: break
    r=run([''.join(v) for v in vs]); bad=[v for v,x in zip(vs,r) if x[0]!=x[1]]
    if not bad: break
    t=min(bad,key=len)
print(''.join(t)); r=run([''.join(t)]); print(*r[0],sep='\n')
