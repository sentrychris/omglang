"""Where two raw films differ first."""
import sys,subprocess,json
f,a,b=sys.argv[1:]
j=json.loads(subprocess.run(["ffprobe","-v","error","-show_streams","-of","json",f],capture_output=True).stdout)["streams"][0]
w,h,p=j["width"],j["height"],j["pix_fmt"]
bps=2 if "10" in p or "12" in p else 1
sx=0 if "444" in p or p.startswith("gbr") else 1; sy=1 if "420" in p else 0
planes=[(w,h)] if p.startswith("gray") else [(w,h),((w+sx)>>sx,(h+sy)>>sy),((w+sx)>>sx,(h+sy)>>sy)]
A,B=open(a,"rb").read(),open(b,"rb").read()
size=sum(x*y for x,y in planes)*bps
print("pictures",len(A)/size,len(B)/size,p,"SAME" if A==B else "")
if A!=B:
    bad=0
    for n in range(min(len(A),len(B))//size):
        if A[n*size:n*size+size]==B[n*size:n*size+size]: continue
        bad+=1
        if bad>1: continue
        o=n*size
        for i,(x,y) in enumerate(planes):
            c=0; first=None
            for r in range(y):
                q=o+r*x*bps
                if A[q:q+x*bps]!=B[q:q+x*bps]:
                    for k in range(x):
                        if A[q+k*bps:q+k*bps+bps]!=B[q+k*bps:q+k*bps+bps]:
                            c+=1
                            if first is None or (r//64,k//64,r//8,k//8)<(first[1]//64,first[0]//64,first[1]//8,first[0]//8): first=(k,r,int.from_bytes(A[q+k*bps:q+k*bps+bps],"little"),int.from_bytes(B[q+k*bps:q+k*bps+bps],"little"))
            print("picture",n,"plane",i,"differs in",c,"of",x*y,"first in coding order (x,y,right,ours)",first)
            o+=x*y*bps
    print("pictures that differ:",bad)
