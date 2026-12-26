import sys,random,json,rgen
R=rgen.R
seed,n=int(sys.argv[1]),int(sys.argv[2]); R.seed(seed)
g={p:rgen.gen(l) for p,l in rgen.table.items()}
SH={"margin":["margin-top","margin-right","margin-bottom","margin-left"],"padding":["padding-top","padding-right","padding-bottom","padding-left"],"inset":["top","right","bottom","left"],"overflow":["overflow-x","overflow-y"],"gap":["row-gap","column-gap"],"overscroll-behavior":["overscroll-behavior-x","overscroll-behavior-y"],
"background":"background-image background-position-x background-position-y background-size background-repeat background-attachment background-origin background-clip background-color".split(),"background-position":["background-position-x","background-position-y"],"mask":"mask-image mask-size mask-repeat mask-origin mask-clip mask-composite mask-mode".split(),"mask-position":[],
"flex":["flex-grow","flex-shrink","flex-basis"],"flex-flow":["flex-direction","flex-wrap"],"outline":["outline-width","outline-style","outline-color"],"list-style":["list-style-position","list-style-image","list-style-type"],"text-decoration":["text-decoration-line","text-decoration-thickness","text-decoration-style","text-decoration-color"],
"font":["font-style","font-variant-caps","font-weight","font-stretch","font-size","line-height","font-family","font-kerning"],"font-variant":["font-variant-ligatures","font-variant-caps","font-variant-numeric","font-variant-east-asian","font-variant-position"],"grid":["grid-template-rows","grid-template-columns","grid-template-areas","grid-auto-flow","grid-auto-rows","grid-auto-columns"],"grid-template":["grid-template-rows","grid-template-columns","grid-template-areas"],
"grid-area":["grid-row-start","grid-column-start","grid-row-end","grid-column-end"],"grid-row":["grid-row-start","grid-row-end"],"grid-column":["grid-column-start","grid-column-end"],"place-content":["align-content","justify-content"],"place-items":["align-items","justify-items"],"place-self":["align-self","justify-self"],"white-space":["white-space-collapse","text-wrap-mode"],
"border-radius":["border-top-left-radius","border-top-right-radius","border-bottom-right-radius","border-bottom-left-radius"],"border-image":["border-image-source","border-image-slice","border-image-width","border-image-outset","border-image-repeat"]}
sides=["top","right","bottom","left"]
for w in ["width","style","color"]: SH["border-"+w]=[f"border-{s}-{w}" for s in sides]
for s in sides: SH["border-"+s]=[f"border-{s}-{w}" for w in ["width","style","color"]]
SH["border"]=SH["border-top"]+SH["border-left"]
for w in ["block","inline"]:
    SH["border-"+w]=[f"border-{w}-{e}-{x}" for e in("start","end") for x in("width","style","color")]
    for x in ("width","style","color"): SH[f"border-{w}-{x}"]=[f"border-{w}-{e}-{x}" for e in("start","end")]
    for e in ("start","end"): SH[f"border-{w}-{e}"]=[f"border-{w}-{e}-{x}" for x in("width","style","color")]
    for m in ("margin","padding","inset"): SH[f"{m}-{w}"]=[f"{m}-{w}-{e}" for e in("start","end")]
def ch(l): return R.choice(l)
def val(p):
    k=R.random()
    if k<.05: return ch(["inherit","initial","unset","INHERIT"])
    if k<.09: return ch(["var(--x)","var(--y, 1px)","1px var(--z)"])
    return g[p]() if p in g else short(p)
def opt(p,q=.5): return val1(p) if R.random()<q else ""
def val1(p): return g[p]()
def js(l,sh=False):
    l=[x for x in l if x]
    if sh: R.shuffle(l)
    return " ".join(l)
def line(o="line-width"): return js([ch([rgen.length(False),"thin","medium"]) if R.random()<.7 else "",ch(["solid","none","dotted","solid"]) if R.random()<.7 else "",rgen.color() if R.random()<.6 else ""],R.random()<.4) or "none"
def layer(kind,last):
    m=kind=="mask"
    pos=rgen.position()+(" / "+rgen.K["two-sizes"]() if R.random()<.4 else "") if R.random()<.4 else ""
    if pos and R.random()<.05: pos=ch(["cover","contain"])
    l=[ch([rgen.image(),"none","url(a)"]) if R.random()<.7 else "",pos,rgen.K["repeat"]() if R.random()<.3 else ""]
    l+=[ch(["border-box","content-box","padding-box"]) if R.random()<.3 else "",ch(["border-box","content-box","padding-box","text" if not m else "no-clip"]) if R.random()<.2 else ""]
    if m: l+=[ch(["add","exclude","subtract"]) if R.random()<.2 else "",ch(["alpha","luminance","match-source"]) if R.random()<.2 else ""]
    else: l+=[ch(["fixed","scroll","local"]) if R.random()<.2 else "",rgen.color() if (last and R.random()<.4) or R.random()<.03 else ""]
    return js(l,R.random()<.5) or "none"
def short(p):
    if p in ("margin","padding","inset","border-width","border-style","border-color"): return rgen.up(lambda: val1(SH[p][0]),4)
    if p in ("overflow","gap","overscroll-behavior") or p[-6:]=="-block" and p!="border-block" or p[-7:]=="-inline" and p!="border-inline" or p[:7]=="border-" and p.split("-")[1] in("block","inline") and p.split("-")[-1] in("width","style","color"): return rgen.up(lambda: val1(SH[p][0]),2)
    if p=="outline": return line()
    if p=="border-radius": return rgen.corners()
    if p=="border-image": return js([ch(["url(a)","none",rgen.image()]) if R.random()<.7 else "", (rgen.K["slices"]()+ch([""," fill"])+ch(["",""," / "+rgen.K["sides"]()," / "+rgen.K["sides"]()+" / "+rgen.K["outsets"]()," / / "+rgen.K["outsets"]()])) if R.random()<.6 else "",rgen.K["fillings"]() if R.random()<.4 else ""],R.random()<.4) or "none"
    if p.startswith("border"): return line()
    if p in("background","mask"):
        k=ch([1,1,1,2,3]); return ", ".join(layer(p,i==k-1) for i in range(k))
    if p in("background-position","mask-position"): return ", ".join(rgen.position() for _ in range(ch([1,1,2])))
    if p=="flex": return ch(["none","auto",rgen.num(False),rgen.num(False)+" "+rgen.num(False),rgen.num(False)+" "+rgen.num(False)+" "+val1("flex-basis"),rgen.num(False)+" "+val1("flex-basis"),val1("flex-basis"),val1("flex-basis")+" "+rgen.num(False),"1 1 0"])
    if p=="flex-flow": return js([opt("flex-direction",.7),opt("flex-wrap",.7)],True) or "row"
    if p=="list-style": return js([opt("list-style-position"),opt("list-style-image"),opt("list-style-type")],True) or "none"
    if p=="text-decoration": return js([opt("text-decoration-line",.8),opt("text-decoration-thickness",.3),opt("text-decoration-style",.3),opt("text-decoration-color",.4)],True) or "none"
    if p=="font":
        if R.random()<.05: return ch(["caption","menu","icon","status-bar"])
        return js([js([opt("font-style",.3),ch(["small-caps","normal"]) if R.random()<.2 else "",opt("font-weight",.3),ch(["condensed","normal","extra-expanded"]) if R.random()<.2 else ""],True),val1("font-size")+(ch(["/"," / "])+val1("line-height") if R.random()<.4 else ""),val1("font-family")])
    if p=="font-variant": return js([opt(x,.3) for x in SH[p]],True) or ch(["normal","none"])
    if p=="grid-template" or p=="grid" and R.random()<.5:
        k=R.random()
        if k<.1: return "none"
        if k<.5: return val1("grid-template-rows")+" / "+val1("grid-template-columns")
        rows=ch([['"a a"','"b c"'],['"a b"'],['"a"','"a"'],['"a ."','"b b"','"c c"']])
        o=[]
        for r in rows: o+=[ch(["","","[x]","[x y]"]),r,ch(["","10px","auto","1fr","minmax(1px, 2fr)"]),ch(["","","[z]"])]
        return js(o)+(" / "+ch(["1fr 2fr","auto","[q] 10px [w]","repeat(2, 1fr)","none","100px"]) if R.random()<.6 else "")
    if p=="grid":
        af=js([ch(["auto-flow","auto-flow","auto-flow dense","dense auto-flow"]),ch(["","","10px","1fr 2fr"])])
        return ch([af+" / "+val1("grid-template-columns"),val1("grid-template-rows")+" / "+af])
    if p in("grid-area","grid-row","grid-column"): 
        m=4 if p=="grid-area" else 2
        l=[val1("grid-row-start") for _ in range(R.randint(1,m))]
        if R.random()<.4: l=[ch(["a","auto","b",x]) for x in l]
        return " / ".join(l)
    if p.startswith("place-"): return val1(SH[p][0])+(" "+val1(SH[p][1]) if R.random()<.6 else "")
    if p=="white-space": return ch(["normal","nowrap","pre","pre-wrap","pre-line","break-spaces",js([opt("white-space-collapse",.7),opt("text-wrap-mode",.7)],True) or "pre"])
    return "1px"
names=sorted(SH)
def clean(v): return v.replace("|"," ").replace("\t"," ")
rows=[]
only=sys.argv[3:]
for i in range(n):
    p=ch(only) if only else names[i%len(names)]
    rel=[p]+SH[p]+[q for q in names if set(SH[q])&set(SH[p])]
    ops=[]
    def decl(imp=.08):
        q=p if R.random()<.35 else ch(rel); v=clean(val(q))
        if R.random()<.06: v=clean(rgen.mutate(v))
        return q,v,"important" if R.random()<imp else ""
    if R.random()<.5:
        ds=[decl() for _ in range(R.randint(1,3))]
        if R.random()<.25: ds=[(q,clean(val(q)),"") for q in SH[p]] ; R.shuffle(ds) if R.random()<.3 else 0
        ops.append("T|"+"; ".join(q+": "+v+(" !important" if m else "") for q,v,m in ds))
    for _ in range(R.randint(0 if ops else 1,3)):
        q,v,m=decl(); ops.append("P|%s|%s|%s"%(q,v,m))
    if R.random()<.15: ops.append("R|"+ch(rel))
    ops.append("G|"+p); ops.append("G|"+ch(rel))
    rows.append("%d\t"%i+"\t".join(ops))
open('bt.in','w').write("\n".join(rows))
open('bt.html','w').write('''<!DOCTYPE html><meta charset=utf-8><body><script>const o=[];for(const row of %s){const s=document.createElement("div").style;
for(const op of row.split("\\t").slice(1)){const p=op.split("|");if(p[0]=="T")s.cssText=p[1];else if(p[0]=="P")s.setProperty(p[1],p[2],p[3]);else if(p[0]=="R")s.removeProperty(p[1]);else o.push(op+" -> "+s.getPropertyValue(p[1])+" "+s.getPropertyPriority(p[1]));}
o.push(row+"\\n => "+s.cssText+" # "+[...s].join(","));}console.log(o.join("\\n"));</script>'''%json.dumps(rows))
