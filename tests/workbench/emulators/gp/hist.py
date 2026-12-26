import sys
f,k,a,b=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); size=16+128+160+16384+1440+46080
d=open(f,'rb').read()[k*size:(k+1)*size]; ch=d[16688:16688+1440]; print('start lcdc %02x wy %d wx %d'%(d[0],d[3],d[4]))
for y in range(a,b):
    e=[('%02x=%d' if ch[10*y+2*i]!=0x40 else '%02x=%02x')%(ch[10*y+2*i],ch[10*y+2*i+1]) for i in range(3)]; print(y,' '.join(e),end='; ')
print()
