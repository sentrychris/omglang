import random,sys,json,pyexpat
r=random.Random(int(sys.argv[1])); n=int(sys.argv[2])
NAMES=['a','b','c','a:b','x:y','é','a-1','_','xml:lang','b.c']
TXT=['t',' ','\n','\r\n','\r','\t','&amp;','&lt;','&#65;','&#x1F600;','&#0;','&#xD;','&#x;','&#99999999999;','&quot;','&apos;','&gt;','>',']]>',']','é','😀','\u0085','\u2028','\ufeff','\x01','\ufffe','&e;','&','<','"',"'",'&#xD800;','&#10;','&#1;','--','?>']
def text(k):
    return ''.join(r.choice(TXT[:9] if r.random()<.93 else TXT) for _ in range(r.randrange(k)))
def attr():
    n=r.choice(NAMES+['xmlns','xmlns:a','xmlns:x','xml:space']); q=r.choice('"\'')
    v=text(4).replace(q,'').replace('<','')
    if n.startswith('xmlns'): v=r.choice(['u','v','http://www.w3.org/XML/1998/namespace','','http://www.w3.org/2000/xmlns/',' u','u'])
    return n+r.choice(['=','=',' = ','\n='])+q+v+q
def el(d):
    m=r.choice(NAMES); a=' xmlns:a="u" xmlns:x="v"' if d==0 and r.random()<.8 else ''
    for _ in range(r.choice([0,0,1,1,2,3])): a+=r.choice([' ',' ','\n','  '])+attr()
    if r.random()<.2: return '<'+m+a+r.choice(['',' '])+'/>'
    kids=''
    for _ in range(r.randrange(0,5 if d<3 else 1)):
        k=r.random()
        kids+=el(d+1) if k<.5 else text(5) if k<.75 else '<!--'+text(4)+'-->' if k<.83 else '<![CDATA['+text(4)+']]>' if k<.93 else '<?'+r.choice(['p','xml','p:q','XmL','p q'])+r.choice(['',' '+text(3)])+'?>'
    return '<'+m+a+'>'+kids+'</'+m+r.choice(['','','',' '])+'>'
def doc():
    s=r.choice(['','','','<?xml version="1.0"?>',"<?xml version='1.0' encoding='UTF-8'?>",'<?xml version="1.0" standalone="yes"?>','<?xml version="1.1"?>','<?xml version="1.0" standalone="no" encoding="UTF-8"?>','<?xml encoding="UTF-8"?>','\n','<!-- c -->','<!DOCTYPE a>','<!DOCTYPE a [<!ENTITY e "x">]>','<!DOCTYPE a [<!ENTITY e "x&#38;amp;">]>'])
    s+=el(0)+r.choice(['','','','\n','<!-- z -->','<?p?>','x','<b/>','&#10;'])
    if r.random()<.35:
        for _ in range(r.randrange(1,3)):
            i=r.randrange(len(s)+1); k=r.random()
            if k<.4: s=s[:i]+s[i+1:]
            elif k<.7: s=s[:i]+r.choice(TXT+['/','=','!','[',':','<a>','</a>'])+s[i:]
            else: j=r.randrange(len(s)+1); s=s[:min(i,j)]+s[max(i,j):] if abs(i-j)<12 else s
    return s
def expat(s,ns):
    p=pyexpat.ParserCreate('UTF-8',' ' if ns else None); root=['',{},[]]; st=[root]
    def start(n,a): e=[n,a,[]]; st[-1][2].append(e); st.append(e)
    def end(n): st.pop()
    def chars(t):
        k=st[-1][2]
        if k and isinstance(k[-1],str): k[-1]+=t
        else: k.append(t)
    p.StartElementHandler=start; p.EndElementHandler=end; p.CharacterDataHandler=chars
    p.Parse(s.encode('utf-8','surrogatepass'),True); return root[2][0]
f=open(sys.argv[3]+'.in','w'); g=open(sys.argv[3]+'.exp','w')
for _ in range(n):
    s=doc()
    try: expat(s,True); out=json.dumps(expat(s,False),sort_keys=True,ensure_ascii=False)
    except pyexpat.ExpatError as e: out='E '+str(e)
    f.write(json.dumps(s)+'\n'); g.write(out+'\n')
