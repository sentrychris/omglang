import socket,sys,os,time,threading,hashlib,random
IP=sys.argv[1]; mb=float(sys.argv[2])
bad=[]
def echo(size,chunk,tag):
    try:
        s=socket.create_connection((IP,7),30); s.settimeout(120)
        data=random.Random(size+chunk).randbytes(size); got=bytearray()
        def rd():
            while 1:
                b=s.recv(65536)
                if not b: break
                got.extend(b)
        t=threading.Thread(target=rd); t.start(); t0=time.time()
        for i in range(0,size,chunk): s.sendall(data[i:i+chunk])
        s.shutdown(1); t.join(150); dt=time.time()-t0
        ok=bytes(got)==data
        if not ok: bad.append((tag,size,len(got)))
        return ok,dt
    except Exception as e:
        bad.append((tag,size,repr(e))); return False,0
def say(*a): print(*a,flush=True)
for size,chunk in [(0,1),(1,1),(1459,1459),(1460,1460),(1461,1461),(3000,7),(100000,100000)]:
    say('echo',size,chunk,*echo(size,chunk,'one'))
ok,dt=echo(int(mb*1e6),65536,'big'); say('big',ok,'%.1f s, %.1f MB/s each way'%(dt,mb/dt if dt else 0))
import subprocess
say(subprocess.run(['ss','-tin'],capture_output=True,text=True).stdout[-600:])
ts=[]; t0=time.time()
for i in range(12):
    t=threading.Thread(target=echo,args=(50000+i*777,3000+i,'par%d'%i)); t.start(); ts.append(t)
for t in ts: t.join()
say('12 at once in %.1f s'%(time.time()-t0))
t0=time.time()
for i in range(150): echo(200+i,1000,'short%d'%i)
say('150 short ones in %.1f s'%(time.time()-t0))
# resets in the middle
import struct
for i in range(20):
    try:
        s=socket.create_connection((IP,7),30); s.sendall(b'x'*20000); s.setsockopt(1,13,struct.pack('ii',1,0)); s.close()
    except Exception as e: bad.append(('reset',i,repr(e)))
say('after 20 resets',echo(100000,5000,'afterreset'))
# reader that stops for a while (zero window on our side)
s=socket.create_connection((IP,7),30); s.setsockopt(1,8,4096); d=os.urandom(400000)
def w():
    s.sendall(d); s.shutdown(1)
t=threading.Thread(target=w); t.start(); time.sleep(4); g=b''
while 1:
    b=s.recv(5000)
    if not b: break
    g+=b
say('slow reader',g==d); 
if g!=d: bad.append(('slow',len(g)))
try:
    socket.create_connection((IP,81),10); bad.append('port 81 open')
except ConnectionRefusedError: say('closed port refuses')
except Exception as e: bad.append(('port81',repr(e)))
# calls from OMG OS to us (UDP port 8 asks for one), some at once
def answer(l,i):
    c,_=l.accept(); c.settimeout(60); d=random.Random(i).randbytes(300000); g=bytearray()
    def w():
        c.sendall(d); c.shutdown(1)
    t=threading.Thread(target=w); t.start()
    while 1:
        b=c.recv(65536)
        if not b: break
        g.extend(b)
    t.join()
    if bytes(g)!=d: bad.append(('called',i,len(g)))
    else: done.append(i)
done=[]; ls=[]; u=socket.socket(2,2)
for i in range(6):
    l=socket.socket(); l.bind(('0.0.0.0',9000+i)); l.listen(5); l.settimeout(30); ls.append(l)
ts=[threading.Thread(target=answer,args=(l,i)) for i,l in enumerate(ls)]
for t in ts: t.start()
for k in range(40):
    if len(done)==6: break
    for i in range(6):
        if i not in done and (k%15==0): u.sendto(struct.pack('>H',9000+i),(IP,8))
    time.sleep(0.3)
for t in ts: t.join(30)
say('called back',sorted(done))
if len(done)<6: bad.append(('calls',done))
u.settimeout(3); r=None
for k in range(6):
    try: u.sendto(b'a.test.lan',(IP,9)); r=u.recv(100); break
    except TimeoutError: pass
say('name',r)
say('BAD' if bad else 'ALL GOOD',bad)
