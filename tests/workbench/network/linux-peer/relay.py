# relay.py: joins QEMU's -netdev socket (we listen) with a tap device; loses, repeats and delays frames
import os,sys,fcntl,struct,socket,select,random,time,heapq
loss,dup,late=[float(x) for x in sys.argv[1:4]]; random.seed(int(sys.argv[4]))
tap=os.open('/dev/net/tun',os.O_RDWR); fcntl.ioctl(tap,0x400454ca,struct.pack('16sH',b'tap0',0x1002))
os.system('ip addr add 10.9.0.1/24 dev tap0; ip link set tap0 up; ip link set lo up')
s=socket.socket(); s.setsockopt(1,2,1); s.bind(('127.0.0.1',5555)); s.listen(1)
open('ready','w').close()
c,_=s.accept(); c.setsockopt(6,1,1)
buf=b''; q=[]; n=0; st=[0,0,0,0]
def out(d,f):
    if d==0: os.write(tap,f)
    else: c.sendall(struct.pack('>I',len(f))+f)
def pas(d,f):
    global n
    st[0]+=1
    if random.random()<loss: st[1]+=1; return
    k=1
    if random.random()<dup: k=2; st[2]+=1
    for _ in range(k):
        if random.random()<late: st[3]+=1; n+=1; heapq.heappush(q,(time.time()+random.random()*0.03,n,d,f))
        else: out(d,f)
while 1:
    t=max(0,q[0][0]-time.time()) if q else 1
    r,_,_=select.select([tap,c],[],[],t)
    while q and q[0][0]<=time.time():
        _,_,d,f=heapq.heappop(q); out(d,f)
    if tap in r: pas(1,os.read(tap,2000))
    if c in r:
        b=c.recv(1<<20)
        if not b: break
        buf+=b
        while len(buf)>=4:
            l=struct.unpack('>I',buf[:4])[0]
            if len(buf)<4+l: break
            pas(0,buf[4:4+l]); buf=buf[4+l:]
print('relay: frames %d lost %d repeated %d late %d'%tuple(st),flush=True)
