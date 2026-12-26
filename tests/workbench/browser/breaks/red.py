# red.py HUNDRED MAX: the pieces of a hundred that differ, each cut down
import json,subprocess,os,sys,re
e=dict(os.environ); e['NODE_PATH']=subprocess.check_output(['npm','root','-g'],text=True).strip()
P='<!DOCTYPE html><meta charset=utf-8><style>*{margin:0}body{font:10px/12px Liberation Mono;width:600px}img{width:6px;height:6px}b.i{display:inline-block;width:6px;height:6px}</style><body><script>%s for (const [t,css,lang,w] of Q) { const d = document.createElement("div"); d.style.cssText = css || ""; d.style.width = w; if (lang) d.lang = lang; d.innerHTML = t; document.body.append(d); const a = d.getBoundingClientRect(); console.log((/c/.test(w)?Math.round(a.width):a.height)+" "+[...d.querySelectorAll(/c/.test(w)?"x":"span,i,b,img")].map(e=>{const r=e.getBoundingClientRect();return Math.round(r.y-a.y)+"+"+Math.round(r.height)}).join(" ")); d.remove() }</script>'
def ask(qs):
    f='/tmp/w/brk/red%d.html'%os.getpid()
    open(f,'w').write(P%('const Q='+json.dumps(qs).replace('</','<\\/')+';'))
    c=subprocess.Popen(['node','/tmp/w/idl/tool/con.js',f,'300'],env=e,cwd='/tmp/w/idl',stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    o=subprocess.run(['/tmp/w/svg/browser','--console','--dump','--size','1292x762','--wait','20000',f],capture_output=True,text=True).stdout
    b=o[:o.index('<!DOCTYPE')].split('\n')[:-1]; a=c.communicate()[0].split('\n')[:-1]
    return list(zip(a,b))
TOK=re.compile(r"<[^>]*>|&\w+;|.",re.S)
def cands(q):
    h,css,lang,w=q; t=TOK.findall(h); n=len(t); out=[]
    if css: out.append([h,'',lang,w])
    if lang: out.append([h,css,'',w])
    # stretches
    for size in (n//2,n//4,n//8,4,2,1):
        if size<1: continue
        for i in range(0,n-size+1,max(1,size//2)):
            seg=t[i:i+size]
            if sum(1 for x in seg if x.startswith('<') and x not in('<img>','<wbr>','<br>'))%2 and size>1: pass
            out.append([''.join(t[:i]+t[i+size:]),css,lang,w])
    # a tag and its end
    st=[]
    for i,x in enumerate(t):
        if re.match(r'<(span|i|b)\b',x): st.append(i)
        elif x.startswith('</') and st: a=st.pop(); out.append([''.join(t[:a]+t[a+1:i]+t[i+1:]),css,lang,w]); 
        if ' ' in x and x.startswith('<') and 'class=i' not in x: out.append([''.join(t[:i]+['<'+x[1:].split(' ')[0]+'>']+t[i+1:]),css,lang,w])
    seen=[]; 
    for o in out:
        if o!=q and o not in seen: seen.append(o)
    return seen
sys.path.insert(0,'/tmp/w/brk')
o='/tmp/w/brk/bw'+sys.argv[1]
def rd(f):
    d={};k=None
    for l in open(f,encoding='utf-8',errors='replace').read().split('\n'):
        m=re.match(r'(\d+) (".*") \{(.*)\} (\w*)$',l)
        if m: k=m[1]; d[k]=[(json.loads(m[2]),m[3],m[4])]
        elif k and l.startswith('    '): d[k].append(l.strip())
    return d
a,b=rd(o+'.a'),rd(o+'.b')
bad=sorted([k for k in a if a[k]!=b.get(k)],key=lambda k:len(a[k][0][0])); done=[]
for k in bad[:int(sys.argv[2])]:
    for x,y in zip(a[k][1:],b[k][1:]):
        if x!=y and not (os.environ.get('NZ') and x.startswith('0px')): w=x.split()[0]; break
    else: continue
    h,css,lang=a[k][0]; h=h.replace('</span></i>','</span>') if 0 else h
    # the wrong end tags go
    t=TOK.findall(h); st=[]; r=[]; skip=0
    for x in t:
        if re.match(r'<(span|i)\b',x): st.append('i' if x.startswith('<i') else 'span'); r.append(x)
        elif x in('</span>','</i>'):
            if st and x=='</'+st[-1]+'>' : r.append(x); st.pop()
        else: r.append(x)
    q=[''.join(r),css,lang,w]; now=ask([q])[0]
    if now[0]==now[1]: q[0]=h; now=ask([q])[0]
    for step in range(60):
        c=cands(q); res=ask(c); hit=[(len(x[0])+len(x[1])+len(x[2]),x,y) for x,y in zip(c,res) if y[0]!=y[1]]
        if not hit: break
        hit.sort(key=lambda z:z[0]); 
        if hit[0][0]>=len(q[0])+len(q[1])+len(q[2]): break
        q,now=hit[0][1],hit[0][2]
    print(k,json.dumps(q,ensure_ascii=False),'\n     C',now[0],'\n     O',now[1],flush=True)
