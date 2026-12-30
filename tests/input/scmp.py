import sys,json,re,collections
def low(s): return "".join(chr(ord(c)+32) if "A"<=c<="Z" else c for c in s)
def upp(s): return "".join(chr(ord(c)-32) if "a"<=c<="z" else c for c in s)
B=" \t\n\r"
names="split split_n words lines count replace replace_n upper lower to_upper to_lower capitalize trim trim_left trim_right starts ends trim_prefix trim_suffix reverse last index contains space digit alpha alnum hex pad_left pad_right center repeat to_int to_float chars".split()
def split(s,t,n=-1):
    if t=="":
        return list(s) if n<0 or n>=len(s) else list(s[:n])+[s[n:]]
    return s.split(t,n) if n>=0 else s.split(t)
def pad(c,k): return (c*(k//len(c)+1))[:k]
def cls(s,f): return s!="" and all(f(c) for c in s)
def toint(s):
    s=s.strip(B)
    if re.fullmatch(r"[+-]?[0-9]+",s,re.A) and -2**63<=int(s)<2**63: return int(s)
    return None
def py(s,t,u,n):
    need=n-len(s)
    L=[x for x in re.split(r"\r\n|\r|\n",s)]
    if L[-1]=="": L.pop()
    ok=need>0 and t!=""
    return [split(s,t),split(s,t,n),[w for w in re.split("[ \t\n\r]+",s) if w],L,s.count(t),s.replace(t,u),s.replace(t,u,n),s.upper(),s.lower(),upp(s),low(s),upp(s[:1])+low(s[1:]),
      s.strip(B),s.lstrip(B),s.rstrip(B),s.startswith(t),s.endswith(t),s.removeprefix(t),s.removesuffix(t),s[::-1],s.rfind(t),s.find(t),t in s,
      cls(s,lambda c:c in B),cls(s,lambda c:"0"<=c<="9"),cls(s,lambda c:c.isascii() and c.isalpha()),cls(s,lambda c:c.isascii() and c.isalnum()),cls(s,lambda c:c in "0123456789abcdefABCDEF"),
      pad(t,need)+s if ok else s, s+pad(t,need) if ok else s, pad(t,need//2)+s+pad(t,need-need//2) if ok else s, s*max(n,0),toint(s),None,list(s)]
c=collections.Counter(); ex={}
for l,o in zip(open(sys.argv[1]),open(sys.argv[2])):
    a=json.loads(l); 
    try: o=json.loads(o)
    except Exception as e: c['no json']+=1; ex.setdefault('no json',[]).append((l,o)); continue
    for k,x,y in zip(names,o,py(*a)):
        if k=="to_float":
            try: y=float(a[0].strip(B)) if re.fullmatch(r"[+-]?([0-9]+\.?[0-9]*|\.[0-9]+)([eE][+-]?[0-9]+)?",a[0].strip(B),re.A) else None
            except: y=None
            try: x=None if x in("none","") else float(x)
            except: pass
        if x!=y or type(x)!=type(y): c[k]+=1; ex.setdefault(k,[]).append((len(l),a,x,y))
print(c)
for k in ex: 
    for e in sorted(ex[k],key=repr)[:4] if k=='no json' else sorted(ex[k],key=lambda e:e[0])[:5]: print(k,e[1:])
