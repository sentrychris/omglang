import re
p='tools/browser/css.omg'; T=open(p).read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
H=[m.groups() for m in pat.finditer(T)]
def pick(i):
    a,b,c=H[i-1]
    if i==1:
        z=c[c.index('# How many pixels of the screen'):c.index('# A token that is a length')]
        z=z.replace('    zoom := z == 1.0 ? 1 : z\n','    zoom := z == 1.0 ? 1 : z\n    sums.set_zoom(zoom)\n')
        return z+a
    if i==2: return c.replace(b,'')if b in c else c
    if i==3: return '            return [0, FONT_SIZES[id] * zoom, id]\n'
    if i==4: return c+a
    if i in (5,6,7,8,9,10,17,20): return a
    if i==11: return a
    if i==14: return c+a
    if i==15: return '    return [0, sums.held(r[0] * zoom)]\n'
    if i==16: return a.replace('and tag != "th" and','and tag != "th" and tag != "bdi" and')
    if i in (18,21): return a+c
    if i==19:
        d=c[c.index('        } elif name == "dir" {'):]
        return a+d
    return None
n=[0]
def one(m):
    n[0]+=1; r=pick(n[0]); return m.group(0) if r is None else r
T=pat.sub(one,T); open(p,'w').write(T); print([ (i+1,len(h[0]),len(h[2])) for i,h in enumerate(H)])
