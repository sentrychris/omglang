import re,subprocess,sys,time
f=sys.argv[1]; s=open(f).read(); end=time.time()+float(sys.argv[2])
toks=re.findall(r'<style.*?</style>|<[^>]*>|[^<]+',s,re.S)
out=[]
for t in toks:
    if t.startswith('<style'):
        inner=t[t.index('>')+1:-8]; out.append(t[:t.index('>')+1]); out+= [x for x in re.split(r'(?<=\})\s*\n',inner)]; out.append('</style>')
    else: out.append(t)
def test(p):
    h=''.join(p); open('/tmp/w/shd/r/n/x.html','w').write(h)
    j=h.replace('<!DOCTYPE html>','<!DOCTYPE html><script>1</script>',1); open('/tmp/w/shd/r/n/xj.html','w').write(j)
    ps=[subprocess.Popen(['/tmp/w/svg/browser','--page-only','--size','620x300','--screenshot',f'/tmp/w/shd/r/n/x{k}.png',f'/tmp/w/shd/r/n/x{k}.html'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL) for k in ('','j')]
    for q in ps: q.wait()
    return open('/tmp/w/shd/r/n/x.png','rb').read()!=open('/tmp/w/shd/r/n/xj.png','rb').read()
if not test(out): print('no difference'); sys.exit()
n=len(out)//2
while n>=1 and time.time()<end:
    i=1; hit=False
    while i<len(out) and time.time()<end:
        p=out[:i]+out[i+n:]
        if test(p): out=p; hit=True
        else: i+=n
    if n==1 and not hit: break
    n=max(1,n//2) if not hit or n>1 else 1
test(out); print(''.join(out))
