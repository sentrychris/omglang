# makes a page that hangs smaller: takes pieces out while it still takes longer than LIMIT
import subprocess,re,sys,time
src=open('/tmp/w/inn/hang.html').read(); i=src.index('<div id=d>')+10; j=src.rindex('</div>')
pre,h,post=src[:i],src[i:j],src[j:]
def slow(x):
    open('/tmp/w/inn/try.html','w').write(pre+x+post)
    try: subprocess.run(['/tmp/w/svg/browser','--screenshot','/tmp/w/inn/x.png','/tmp/w/inn/try.html'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=1.0); return False
    except subprocess.TimeoutExpired: return True
toks=re.findall(r'<[^>]*>|[^<]+',h); t0=time.time(); n=max(1,len(toks)//2)
while time.time()-t0<100:
    k=0; done=False
    while k<len(toks) and time.time()-t0<100:
        t=toks[:k]+toks[k+n:]
        if slow(''.join(t)): toks=t; done=True
        else: k+=n
    if n==1 and not done: break
    n=max(1,n//2) if not done else n
print(''.join(toks))
