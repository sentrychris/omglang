import sys, numpy as np, subprocess, os
import pillow_heif as ph
from PIL import Image
print("libheif", ph.libheif_version())
for f in sys.argv[1:]:
    b=os.path.basename(f); raw=f"o/{b}.raw"
    if os.path.exists(raw): os.remove(raw)
    say=subprocess.run(["./d",f,raw],capture_output=True,text=True); say=(say.stdout+say.stderr).strip().split("\n")[-1][:110]
    try:
        h=ph.open_heif(f); im=h.to_pillow(); icc=h.info.get("icc_profile"); r=np.array(im.convert("RGBA")).astype(int)
        if icc:
            from PIL import ImageCms; import io
            q=ImageCms.profileToProfile(im.convert("RGB"),ImageCms.ImageCmsProfile(io.BytesIO(icc)),ImageCms.createProfile("sRGB"),renderingIntent=1); r[:,:,:3]=np.array(q); print("   ",ImageCms.getProfileDescription(ImageCms.ImageCmsProfile(io.BytesIO(icc))).strip())
        n=h.info.get("nclx_profile"); extra=f"{h.mode} icc={len(icc) if icc else icc} nclx={(n or {}).get('color_primaries')} n={len(h)}"
    except Exception as e: r=None; extra=repr(e)[:80]
    if r is None or not os.path.exists(raw): print(b,"| ours:",say,"| theirs:",extra if r is None else r.shape); continue
    w,h=map(int,say.split()[:2]); o=np.fromfile(raw,np.uint8).astype(int).reshape(h,w,4)
    if o.shape!=r.shape: print(b,"SIZE",r.shape,o.shape,extra); continue
    d=np.abs(o-r); ok=((o[:,:,:3]>0)&(o[:,:,:3]<255)&(r[:,:,:3]>0)&(r[:,:,:3]<255)).all(2)
    if d.max()>2 and ok.any(): extra+=" bright %.1f"%min(np.abs(((o-r)[:,:,:3]*k).sum(2))[ok].max() for k in ([.299,.587,.114],[.2126,.7152,.0722]))
    print(b,w,h,"max",*d.max((0,1)),"mean",*d.mean((0,1)).round(2),extra)
