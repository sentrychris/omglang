# info.py ROM : the DMAs
import sys
d=open('r/'+sys.argv[1],'rb').read(); 
for i in range(2*int(sys.argv[2])-8,2*int(sys.argv[2])+4): print(i, list(d[0x7000+3*i:0x7003+3*i]),end=' ')
print()
