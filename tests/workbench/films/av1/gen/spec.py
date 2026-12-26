import re
s=open("/tmp/av1/spec/spec.txt").read()
K={}
for m in re.finditer(r"\n\s*([A-Z][A-Z0-9_]+)\s*\|\s*(-?\d+)\s*\|",s): K.setdefault(m[1],int(m[2]))
T={}
for m in re.finditer(r"\n\s*([A-Z][A-Za-z0-9_]*)((?:\[[^\]\n]*\])+)\s*=\s*\{",s):
    i=m.end()-1; d=0; j=i
    while True:
        if s[j]=="{": d+=1
        elif s[j]=="}":
            d-=1
            if d==0: break
        j+=1
    T.setdefault(m[1],(re.findall(r"\[\s*([^\]]*?)\s*\]",m[2]),s[i:j+1]))
def flat(name): return [x for x in re.findall(r"-?\w+",T[name][1])]
def nums(name): return [int(x) for x in flat(name)]
