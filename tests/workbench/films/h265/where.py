# where.py FILM A.yuv B.yuv W H [BYTES]: the first places where two outputs differ
import sys
a=open(sys.argv[1],'rb').read(); b=open(sys.argv[2],'rb').read(); w,h=int(sys.argv[3]),int(sys.argv[4]); n=int(sys.argv[5]) if len(sys.argv)>5 else 1
fs=w*h*3//2*n
for f in range(min(len(a),len(b))//fs):
    x=a[f*fs:(f+1)*fs]; y=b[f*fs:(f+1)*fs]
    if x!=y:
        d=[i for i in range(0,fs,n) if x[i:i+n]!=y[i:i+n]]
        i=d[0]//n
        if i<w*h: p=('Y',i%w,i//w)
        else:
            i-=w*h; c=w*h//4; p=('UV'[i//c],i%c%(w//2),i%c//(w//2))
        print('picture',f,'differs in',len(d),'first',p,'ours',x[d[0]:d[0]+n].hex(),'other',y[d[0]:d[0]+n].hex())
