# ours against libheif without the steps, which are done here with numpy
import sys,io,struct,subprocess,numpy as np,pillow_heif as ph
sys.path.insert(0,"/tmp/w/h265/tests/video/heic"); sys.dont_write_bytecode=True
import make
real=make.steps; log=[]; bad=0
def plain(r,w,h):
    s=real(r,w,h); log.extend(s[0]); return [],s[1],s[2]
n=0
first=[False]; whole=make.File.bytes
def part(self,main):
    if first[0] and [i for i in self.items if i[0]==main and i[1]=="iden"]: main=[b[0] for k,a,b in self.ties if k=="dimg" and a==main][0]
    return whole(self,main)
make.File.bytes=part
for seed in range(int(sys.argv[1]),int(sys.argv[1])+int(sys.argv[2])):
    make.steps=real; b=make.film(seed); log.clear(); make.steps=plain; first[0]=True; p=make.film(seed); first[0]=False
    if b"iovl" in b: continue
    f=f"/tmp/hevc/heic/rs/{seed}.heic"; open(f,"wb").write(b)
    say=subprocess.run(["/tmp/hevc/heic/d",f,f+".raw"],capture_output=True,text=True)
    if say.returncode: print(seed,(say.stdout+say.stderr)[-100:]); continue
    im=ph.open_heif(io.BytesIO(p)).to_pillow(); 
    a=np.asarray(im.convert("RGBA")).astype(int)
    for x,_ in log:
        k=x[4:8]; d=x[8:]
        if k==b"irot": a=np.rot90(a,d[0])
        elif k==b"imir": a=a[:,::-1] if d[0] else a[::-1]
        else:
            q=struct.unpack(">8i",d); w,h=q[0]//q[1],q[2]//q[3]; X=(a.shape[1]-w)/2+q[4]/q[5]; Y=(a.shape[0]-h)/2+q[6]/q[7]
            assert X==int(X) and Y==int(Y); a=a[int(Y):int(Y)+h,int(X):int(X)+w]
    w,h=map(int,say.stdout.split()[:2]); o=np.fromfile(f+".raw",np.uint8).reshape(h,w,4).astype(int); n+=1
    if a.shape!=o.shape: print(seed,"SIZE",a.shape,o.shape,[x[4:8] for x,_ in log]); continue
    e=np.abs(a-o).max((0,1))
    if e.max()>2: print(seed,e,[x[4:8] for x,_ in log])
print(n,"compared")
