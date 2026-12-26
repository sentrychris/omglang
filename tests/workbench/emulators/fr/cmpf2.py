import glob,collections
def pix(p):
    b=open(p,'rb').read(); w,h=map(int,b.split(b'\n')[1].split()); return w,h,b[-w*h*3:]
def crop(w,h,b):
    if w==160: return b
    return b''.join(b[((y+40)*256+48)*3:((y+40)*256+208)*3] for y in range(144))
near=lambda x,y:sum(any(abs(x[3*i+k]-y[3*i+k])>8 for k in range(3)) for i in range(len(x)//3))
g=collections.defaultdict(list)
for a in sorted(glob.glob('/tmp/w/fr/o/*.ppm')):
    w,h,x=pix(a); W,H,y=pix(a.replace('/o/','/r/'))
    ins=near(crop(w,h,x),crop(W,H,y)); al=near(x,y) if w==W else -1
    shades=len(set(zip(*[iter(crop(w,h,x))]*3)))
    g[a.split('/')[-1].rsplit('.',2)[0]].append((w,ins,al))
for k,v in g.items():
    print(k,v)
