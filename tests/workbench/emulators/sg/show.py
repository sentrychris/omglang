import sys
d=open(sys.argv[1],'rb').read(); size=32768+46080+256
for k in map(int,sys.argv[2:]):
    r=d[k*size:(k+1)*size]; p=0x1000; o=[]
    while True:
        op=r[p]
        if op==0: break
        if op==1:
            n=r[p+1]; q=r[p+2:p+2+16*n]; o.append('%02x[%d]:%s'%(q[0]>>3,n,q[1:14].hex())); p+=2+16*n
        elif op in(2,3): o.append(('wait ' if op==2 else 'page ')+str(r[p+1])); p+=2
        else: o.append('pads'); p+=1
    print(k,'; '.join(o))
