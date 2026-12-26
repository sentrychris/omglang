import struct,sys
f,k,X,Y=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); size=0x60+2048+98304+76800
d=open(f,'rb').read()[k*size:(k+1)*size]; io=struct.unpack('<48H',d[:0x60]); pal=struct.unpack('<1024H',d[0x60:0x860]); oam=struct.unpack('<512H',d[0x460:0x860]); vr=d[0x860:0x860+98304]
W=[[8,16,32,64],[16,32,32,64],[8,8,16,32]]; H=[[8,16,32,64],[8,8,16,32],[16,32,32,64]]
print('dispcnt %04x mosaic %04x bldcnt %04x'%(io[0],io[0x26],io[0x28]))
for i in range(128):
    a,b,c=oam[4*i:4*i+3]
    if a&0x300==0x200: continue
    sh=a>>14; 
    if sh==3: continue
    w,h=W[sh][b>>14],H[sh][b>>14]; bw,bh=(w*2,h*2) if a&0x300==0x300 else (w,h)
    x=b&511; x-=512 if x>=256 else 0; ty=(Y-(a&255))&255; tx=X-x
    if not(0<=tx<bw and ty<bh): continue
    if a&0x100:
        g=(b>>9&31)*16; pa,pb,pc,pd=[(v^0x8000)-0x8000 for v in (oam[g+3],oam[g+7],oam[g+11],oam[g+15])]
        ux=(pa*(tx-bw//2)+pb*(ty-bh//2)+w*128)>>8; uy=(pc*(tx-bw//2)+pd*(ty-bh//2)+h*128)>>8
        if not(0<=ux<w and 0<=uy<h): continue
        tx,ty=ux,uy
    else:
        if b&0x1000: tx=w-1-tx
        if b&0x2000: ty=h-1-ty
    t=c&1023; eight=a>>13&1
    if io[0]&0x40: n=t+((ty//8*(w//8)+tx//8)<<eight)
    else: n=((t+(ty//8<<5))&0x3E0)|((t&(~1 if eight else -1))+(tx//8<<eight))&31
    if eight: v=vr[0x10000+((n*32+ty%8*8+tx%8)&0x7FFF)]; col=pal[256+v]
    else: v=vr[0x10000+((n*32+ty%8*4+tx%8//2)&0x7FFF)]>>(tx%2*4)&15; col=pal[256+(c>>12)*16+v]
    print('sprite',i,'prio',c>>10&3,'mode',a>>10&3,'mos',a>>12&1,'aff',a>>8&1,'8bpp',eight,'x',x,'y',a&255,w,h,'flip',b>>12&3,'v',v,'col %04x'%(col&0x7FFF))
print('ours/mgba see above; mgba %04x'%struct.unpack_from('<H',d,0x860+98304+2*(Y*240+X)))
for b in range(4):
    if (io[0]&7) or not io[0]>>(8+b)&1: continue
    c=io[4+b]; hx,vy=io[8+2*b],io[9+2*b]; sx=X+(hx&511); sy=Y+(vy&511); sz=c>>14
    m=(c>>8&31)*2048
    if sz&1 and sx&256: m+=2048
    if sz&2 and sy&256: m+=2048*(2 if sz==3 else 1)
    e=struct.unpack_from('<H',vr,m+(sy>>3&31)*64+(sx>>3&31)*2)[0]; r=sy&7; q=sx&7
    if e&0x800:r=7-r
    if e&0x400:q=7-q
    if c&0x80: at=(c>>2&3)*16384+(e&1023)*64+r*8+q; v=vr[at] if at<65536 else 0; col=pal[v]
    else: at=(c>>2&3)*16384+(e&1023)*32+r*4+q//2; v=(vr[at]>>(q%2*4)&15) if at<65536 else 0; col=pal[(e>>12)*16+v]
    print('bg',b,'prio',c&3,'v',v,'col %04x'%(col&0x7FFF),'at %x'%at)
print('win',['%04x'%x for x in io[0x20:0x26]])
for z in sys.argv[5:]: print(z,[('%x'%i) for i in range(512) if pal[i]&0x7FFF==int(z,16)])
print('backdrop %04x'%(pal[0]&0x7FFF))
