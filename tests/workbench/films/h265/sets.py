import sys,hashlib
a=open(sys.argv[1],'rb').read(); b=open(sys.argv[2],'rb').read(); fs=int(sys.argv[3])*int(sys.argv[4])*3//2
f=lambda x:[hashlib.md5(x[i:i+fs]).hexdigest()[:5] for i in range(0,len(x),fs)]
print(' '.join(f(a))); print(' '.join(f(b)))
