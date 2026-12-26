# vote.py ours ffmpeg de265: samples where ours is like neither (by bytes)
import sys
a,b,c=[open(p,'rb').read() if __import__('os').path.exists(p) else b'' for p in sys.argv[1:4]]
n=len(a)
if a==b and a==c: print('same'); sys.exit()
if len(b)!=n: b=b''
if len(c)!=n: c=b''
if not b and not c: print('NOBODY'); sys.exit()
if not b: print('de only', 'same' if a==c else 'DIFF'); sys.exit()
if not c: print('ff only', 'same' if a==b else 'DIFF'); sys.exit()
x=sum(1 for i in range(n) if a[i]!=b[i] and a[i]!=c[i]); y=sum(1 for i in range(n) if a[i]!=b[i] and b[i]==c[i])
print('neither',x,'theyagree',y,'ff',sum(1 for i in range(n) if a[i]!=b[i]),'de',sum(1 for i in range(n) if a[i]!=c[i]))
