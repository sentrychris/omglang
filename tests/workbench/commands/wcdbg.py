import subprocess,random
E={'LC_ALL':'C.UTF-8'}
def f(b,o='-mL'): return [subprocess.run([x+'/wc',o],input=b,capture_output=True,env=E).stdout.split() for x in ('/usr/bin','/tmp/ub')]
r=random.Random(5); seen=set()
for i in range(6000):
    k=r.randint(1,4); b=bytes([r.randrange(0xc2,0xf5)]+[r.randrange(0x70,0xc4) for _ in range(k)])
    x,y=f(b)
    if x!=y and len(seen)<12: seen.add(b); print(b,x,y, b.decode('utf8','replace').encode('unicode_escape'))
