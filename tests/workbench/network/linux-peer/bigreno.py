import socket,sys,os,time,threading,hashlib,random
IP=sys.argv[1]; mb=float(sys.argv[2])
bad=[]
def echo(size,chunk,tag):
    try:
        s=socket.create_connection((IP,7),30); s.settimeout(120); s.setsockopt(6,13,b'reno')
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
for i in range(5):
    ok,dt=echo(int(mb*1e6),65536,'big'); say('big',ok,'%.1f s, %.1f MB/s each way'%(dt,mb/dt if dt else 0))
