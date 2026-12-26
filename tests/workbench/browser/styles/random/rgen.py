import sys,random,json
seed,n=int(sys.argv[1]),int(sys.argv[2]); R=random.Random(seed); c=R.choice
def sel(d=0):
    s=[]
    for _ in range(c([1,1,1,2,3])):
        k=c(["a","b","i","div","p","*",".x",".y","#d","#e","[t]","[t=v]","[t='v']",":hover",":not(.x)",":is(a,.y)",":first-child",":nth-child(2n + 1)","::before",":foo","&","a.x","p.y","A","DIV:not(.x,.y)",":where(b)","b:last-child",":has(b)",".x\\:y"," ","*|a"])
        s.append(k)
    t=c([" ",">"," > ","+","~"," ~ ","  ",""]).join(s)
    if R.random()<.25: t+=c([",",", ",",,"])+sel(1) if d<2 else ""
    return t
def val(p):
    return {"color":["red","BLUE","#0f0","rgb(1,2,3)","foo","rgb(1 2 3 / 50%)"],"width":["1px","20PX","3em","-1px","50%","calc(1px + 2px)","var(--v)","1"],"margin":["1px","1px 2px","auto","0 1px 2px","foo","var(--v)"],"margin-top":["3px","foo","-2px"],"--v":["7px","","{a:b}"," 8px ","var(--w)"],"top":["1px","auto"],"display":["block","none","flex","foo"],"border":["1px solid","2px dashed red","none","solid"],"content":["'x'","\"}\"","none","'a\\'b'"],"background":["red","url(x;y.png)","url( 'a b' ) no-repeat","none"],"opacity":[".5","2","50%"],"foo":["1"],"z-index":["3","1.5"]}[p]
P=["color","color","width","width","margin","margin-top","--v","top","display","border","content","background","opacity","foo","z-index"]
def decl():
    p=c(P); v=c(val(p)); q=p if R.random()<.9 else p.upper()
    t=q+c([":",": "," : ",":"])+v
    if R.random()<.12: t+=c(["!important"," ! important "," !IMPORTANT","!foo"])
    if R.random()<.04: t=c([p,p+" "+v,":"+v,p+":",v+";;","("+t,t+")",t+"]","{"+t+"}",t+"{x}","'"+t,"/*"+t+"*/",t+"/* ; */","@foo;","@foo{a:b}","\\"+t])
    return t
def body(d):
    out=""
    for _ in range(c([0,1,1,2,2,3])):
        if d<3 and R.random()<.18: out+=rule(d+1,True)
        else: out+=decl()+c([";",";",";",";","; ",";\n"," ;",";;",""])
    if R.random()<.03: out+=c(["}","{",")","(","'","<!--","-->","]"])
    return out
def rule(d,inside=False):
    r=R.random()
    if r<(.75 if not inside else .7): return (c(["","","","> ","+ ","&"," &:hover "]) if inside else "")+sel()+c(["{"," {","\n{ "])+body(d)+"}"
    if r<.85: return "@media "+c(["print","screen","(min-width:1px)","(max-width: 1PX)","foo and","not print","screen,print","","all and (min-width:1px) and (max-width:99999px)"])+"{"+(body(d+1) if inside else rules(d+1))+"}"
    if r<.9: return "@supports "+c(["(color:red)","(foo:bar)","not (foo:bar)","(color:red) and (width:1px)","(color:red) or (foo:bar)","foo","selector(a>b)","selector(:foo)"])+"{"+(body(d+1) if inside else rules(d+1))+"}"
    if r<.94: return "@layer "+c(["a","b","","a.b"])+"{"+(body(d+1) if inside else rules(d+1))+"}"
    if inside: return c(["@layer a;","@foo;","@foo{}","@font-face{font-family:x}"])
    return c(["@layer a,b;","@import 'x.css';","@charset 'x';","@keyframes k{from{top:1px}50%,60%{color:RED}foo{}}","@foo{a{}}","@foo;","@font-face{font-family:X;src:url(x)}","@namespace url(x);","@page{margin:1cm}","@property --v{syntax:'*';inherits:true}","@container (min-width:1px){a{top:1px}}"])
def rules(d):
    out=""
    for _ in range(c([0,1,1,2,3])):
        out+=(rule(d) if d<4 else sel()+"{"+decl()+"}")+c([""]*12+["\n"," ",";","}",")","/* a{} */","<!--","-->","{}","a","'","\\"])
    return out
json.dump([rules(0) or "a{}" for _ in range(n)],open('/tmp/w/sty/r/rg.json','w'))
t=open('/tmp/w/sty/r/rg.html').read()
open('/tmp/w/sty/r/rgo.html','w').write(t.replace('__V',json.dumps(json.load(open('/tmp/w/sty/r/rg.json'))).replace('</','<\\/')))
