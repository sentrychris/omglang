
import sys,subprocess
f=sys.argv[1]; size=16+128+160+16384+1440+46080; D=open(f,'rb').read(); n=0
for l in subprocess.run(['./our',f],capture_output=True,text=True).stdout.split('\n'):
    if 'dots' not in l or n>=int(sys.argv[2]): continue
    n+=1; k=int(l.split(':')[0]); d=D[k*size:(k+1)*size]; ch=d[16688:16688+1440]
    t=subprocess.run(['./our',f,str(k)],capture_output=True,text=True).stdout.split('\n')
    pts=[(int(z.split()[1]),int(z.split()[3])) for z in t if z.startswith('x ')]; x,y=pts[0]; st={0x40:d[0],0x42:d[1],0x43:d[2],0x4A:d[3],0x4B:d[4]}
    for q in range(0,y):
        if f[0]=='c' and 'r' not in f: break
        for i in range(3): st[ch[10*q+2*i]]=ch[10*q+2*i+1]
    last=[('%02x'%ch[10*(y-1)+2*i],'%02x'%ch[10*(y-1)+2*i+1]) for i in range(3)] if y else ''
    print(l[:44],'| at y',y,'x',[p[0] for p in pts if p[1]==y][:8],'lcdc %02x scy %d scx %d(&7=%d) wy %d wx %d'%(st[0x40],st[0x42],st[0x43],st[0x43]&7,st[0x4A],st[0x4B]),last)
