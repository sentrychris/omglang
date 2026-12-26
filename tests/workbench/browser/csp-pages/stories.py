# stories.py SEED N: pages with made-up rules
import random,sys,json,hashlib,base64
r=random.Random(int(sys.argv[1]))
H=['http://www.one.test','http://one.test','http://cdn.one.test','http://two.test','http://two.test:81','http://www.one.test:81']
INL=['log("i1")','log("i2")',' log("i3 é") ','log("i4")']
STY=['#s0{margin-left:11px}','#s0{margin-left:12px}']
ATT=['margin-left:13px','margin-left:14px']
HAN=["log('h1')","log('h2')"]
LNK=["log('l1')"]
def h(alg,t): return alg+'-'+base64.b64encode(hashlib.new(alg,t.encode()).digest()).decode()
def js(k): return f'log("e "+{json.dumps(k)})'
def words(kind):
    out=[]
    for _ in range(r.choice([0,1,1,2,2,3,4])):
        c=r.random()
        if c<.35:
            w=r.choice(H+['one.test','*.one.test','*.test','two.test:*','two.test:81','*:81','http://*.one.test','http://*','https://two.test','http://two.test:80','HTTP://TWO.test','www.one.test:80'])
            if r.random()<.35 and '*' != w[-1]: w+=r.choice(['/','/a/','/a/x.js','/b','/a','/%61/','/A/','/a/x.js?q'])
        elif c<.5: w=r.choice(["'self'","'SELF'","*","http:","https:","data:","'none'","*:*"])
        elif c<.62: w="'unsafe-inline'"
        elif c<.7: w="'unsafe-eval'"
        elif c<.78: w="'unsafe-hashes'"
        elif c<.86: w="'strict-dynamic'"
        elif c<.92: w=r.choice(["'nonce-abc'","'nonce-abc'","'nonce-ABC'","'nonce-'","'nonce-a!'","'nonce-abc","nonce-abc","'nonce-abc='","'nonce-abc=='","'nonce-abc==='","'nonce-a=c'","'sha1-abcd'","'sha256-'","'sha256-abcd'","'sha256-a!'","'SHA256-abcd'","'sha-256-abcd'","'nonce-=='","'nonce-a/b+c_-'"])
        else:
            w="'"+h(r.choice(['sha256','sha384','sha512']),r.choice({'script-src':INL+HAN+LNK,'style-src':STY+ATT}.get(kind[:len('script-src')] if kind.startswith('script') else kind[:9],INL)))+"'"
            if r.random()<.2: w=w.replace('+','-').replace('/','_')
        out.append(w)
    return out
def policy():
    p=[]
    for _ in range(r.choice([1,1,2,3,4])):
        d=r.choice(['default-src','script-src','script-src','script-src-elem','script-src-attr','style-src','style-src-elem','style-src-attr','img-src','connect-src','base-uri','frame-ancestors','object-src','Script-Src','nonsense'])
        w=words(d.lower())
        if d.lower() in('default-src','script-src','script-src-elem') and r.random()<.9: w.insert(r.randrange(len(w)+1),'http://www.one.test/ok/')
        if d.lower()=='default-src' and r.random()<.0: pass
        p.append(d+(' '+' '.join(w) if w else ''))
    return r.choice(['; ',';',' ; ']).join(p)
def addr(ext):
    a=r.choice(H)+r.choice(['/a/x','/b/x','/%61/x','/a/y'])+ext
    if r.random()<.2: a=r.choice(H)+'/to?u='+a
    return a
def attrs():
    o=''
    if r.random()<.3: o+=' nonce="'+r.choice(['abc','abc','xyz','ABC','','a!','abc=','abc==='])+'"'
    return o
import html
def e(s): return html.escape(s,quote=True)
def integ(k):
    c=r.random(); t=js(k)
    if c<.75: return ''
    v=[h(r.choice(['sha256','sha384','sha512']),r.choice([t,t,'wrong'])) for _ in range(r.choice([1,1,2]))]
    if r.random()<.15: v.append(r.choice(['md5-abc','sha256','SHA256-xx']))
    if r.random()<.15: v[0]=v[0]+'?x'
    if r.random()<.15: v[0]=v[0].replace('+','-').replace('/','_')
    return ' integrity="'+' '.join(v)+'"'+r.choice(['',' crossorigin'])
def bits():
    t=''
    for _ in range(r.randint(1,3)):
        t+=r.choice([lambda:f'<script{attrs()}>{r.choice(INL)}</script>',lambda:f'<script{attrs()} src="{addr(".js")}#w{r.randrange(99)}"></script>',lambda:f'<p class=att style="{r.choice(ATT)}">.</p>',lambda:f'<style{attrs()}>{r.choice(STY)}</style>',lambda:f'<img src="{addr(".png")}">',lambda:f'<button class=han onclick="{r.choice(HAN)}">b</button>'])()
    return t
for i in range(int(sys.argv[2])):
    head=[policy() for _ in range(r.choice([1,1,1,2]))]
    meta=[policy()] if r.random()<.25 else []
    if meta and r.random()<.4: head=[]
    b='<!DOCTYPE html><html><head><meta charset=utf-8>'+''.join(f'<meta http-equiv="Content-Security-Policy" content="{e(m)}">' for m in meta)
    b+=f'<script{r.choice([""," nonce=abc"])} src="http://www.one.test/ok/r.js"></script>'
    if r.random()<.3: b+=f'<base href="{r.choice(H)}/base/">'
    b+='</head><body><p id=s0>.</p>'
    if r.random()<.15: b+=r.choice(['<div>%s</div>','%s','<svg>%s</svg>'])%f'<meta http-equiv="Content-Security-Policy" content="{e(policy())}">'
    if r.random()<.5: b+=f'<script{r.choice([""," nonce=abc"," nonce=abc"])} src="http://www.one.test/ok/w.js" data-w="{e(bits())}"></script>'
    n=0
    for _ in range(r.randint(3,8)):
        n+=1; c=r.random(); k=f'k{n}'
        if c<.2: b+=f'<script{attrs()}>{r.choice(INL)}</script>'
        elif c<.5: b+=f'<script{attrs()}{integ(k)} src="{addr(".js")}{"&" if 0 else ""}#{k}"></script>'
        elif c<.6: b+=f'<style{attrs()}>{r.choice(STY)}</style>'
        elif c<.7: b+=f'<link rel=stylesheet{attrs()} href="{addr(".css")}">'
        elif c<.78: b+=f'<p class=att style="{r.choice(ATT)}">.</p>'
        elif c<.88: b+=f'<img src="{r.choice([addr(".png"),addr(".png"),"data:image/gif;base64,R0lGODlhAQABAAAAACw="])}">'
        elif c<.95: b+=f'<button class=han onclick="{r.choice(HAN)}">b</button>'
        else: b+=f'<a class=lnk href="javascript:{LNK[0]}">l</a>'
    ops=[]
    for _ in range(r.randint(1,5)):
        ops.append(r.choice([['eval'],['Function'],['timer'],['fetch',addr('.txt')],['fetch',addr('.txt')],['script',addr('.js'),r.choice(['','','abc'])],['inline',r.choice(INL),r.choice(['','abc'])],['attr',r.choice(ATT)],['style',r.choice(STY),r.choice(['','abc'])],['handler',r.choice(HAN)],['inner',bits()],['inner',bits()],['adjacent',bits()],['frag',bits()],['frag',bits()],['parsed',bits()],['clone',bits()],['copy'],['nonces'],['unnonce'],['renonce','abc'],['write',bits()],['blank',r.choice(INL),r.choice(['','abc'])],['plain',bits().replace('<script','<script type=text/plain')],['latemeta',policy()],['meta',policy()],['meta',policy()],['outer',bits()]]))
    b+=f'<div id=ops hidden>{e(json.dumps(ops))}</div></body></html>'
    print(json.dumps({'head':head,'body':b,'ops':ops}))
