import sys; sys.path.insert(0,"/tmp/av1/gen")
from spec import *
q=[int(x) for x in re.findall(r"\b\d+\b",re.sub(r"/\*.*?\*/|//.*","",T["Quantizer_Matrix"][1]))]
import numpy as np
S=[(4,4),(8,8),(16,16),(32,32),(4,8),(8,4),(8,16),(16,8),(16,32),(32,16),(4,16),(16,4),(8,32),(32,8)]
def get(l,p):
    o=(l*2+p)*3344; r={}
    for w,h in S:
        r[w,h]=np.array(q[o:o+w*h]).reshape(h,w); o+=w*h
    return r
if __name__=="__main__":
    ok={}
    for l in range(15):
        for p in range(2):
            r=get(l,p)
            for w,h in S:
                ok.setdefault(("T",w,h),[]).append((r[w,h].T==r[h,w]).all())
                for W,H in S:
                    if W>=w and H>=h and (W,H)!=(w,h):
                        for a in range(W//w):
                            for b in range(H//h):
                                ok.setdefault((w,h,"from",W,H,a,b),[]).append((r[W,H][b::H//h,a::W//w]==r[w,h]).all())
    for k,v in ok.items():
        if all(v): print(k)
