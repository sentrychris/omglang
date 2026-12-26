# relay3.py DELAY_MS MBIT QUEUE_KB LOSS SEED: joins QEMU's -netdev socket with a tap device; a line with a delay, a rate and a queue
import os,sys,fcntl,struct,socket,select,random,time
from collections import deque
delay=float(sys.argv[1])/1000; rate=float(sys.argv[2])*1e6/8; cap=float(sys.argv[3])*1024; loss=float(sys.argv[4]); random.seed(int(sys.argv[5]))
tap=os.open('/dev/net/tun',os.O_RDWR|os.O_NONBLOCK); fcntl.ioctl(tap,0x400454ca,struct.pack('16sH',b'tap0',0x1002))
os.system('ip addr add 10.9.0.1/24 dev tap0; ip link set tap0 up; ip link set lo up; ip link set tap0 txqueuelen 20000')
s=socket.socket(); s.setsockopt(1,2,1); s.bind(('127.0.0.1',5555)); s.listen(1)
open('ready','w').close()
c,_=s.accept(); c.setsockopt(6,1,1)
buf=b''; q=[deque(),deque()]; free=[0.0,0.0]; st=[0,0,0]
def pas(d,f,now):
    st[0]+=1
    if random.random()<loss: st[1]+=1; return
    start=max(free[d],now)
    if (start-now)*rate>cap: st[2]+=1; return      # the queue is full
    free[d]=start+len(f)/rate
    q[d].append((free[d]+delay,f))
STALL=float(os.environ.get('STALL','0'))      # every two seconds the line stands still for so long
def flush(now):
    if STALL and now%2.0<STALL: return
    while q[0] and q[0][0][0]<=now: os.write(tap,q[0].popleft()[1])
    if q[1] and q[1][0][0]<=now:
        out=[]
        while q[1] and q[1][0][0]<=now: f=q[1].popleft()[1]; out.append(struct.pack('>I',len(f))+f)
        c.sendall(b''.join(out))
end=time.time()+float(os.environ.get('LIFE','100'))
while time.time()<end:
    now=time.time(); nxt=min([x[0][0] for x in q if x] or [now+1])
    if STALL and now%2.0<STALL: nxt=max(nxt,now-now%2.0+STALL)
    r,_,_=select.select([tap,c],[],[],max(0,min(nxt-now,1)))
    now=time.time(); flush(now)
    if tap in r:
        try:
            for _ in range(64): pas(1,os.read(tap,2000),now)
        except BlockingIOError: pass
    if c in r:
        b=c.recv(1<<20)
        if not b: break
        buf+=b
        while len(buf)>=4:
            l=struct.unpack('>I',buf[:4])[0]
            if len(buf)<4+l: break
            pas(0,buf[4:4+l],now); buf=buf[4+l:]
print('relay: frames %d lost %d dropped %d'%tuple(st),flush=True)
