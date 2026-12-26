# relay.py: joins QEMU's -netdev socket (we listen) with a tap device; loses, repeats and delays frames
import os,sys,fcntl,struct,socket,select,random,time,heapq
loss,dup,late=[float(x) for x in sys.argv[1:4]]; random.seed(int(sys.argv[4]))
tap=os.open('/dev/net/tun',os.O_RDWR); fcntl.ioctl(tap,0x400454ca,struct.pack('16sH',b'tap0',0x1002))
os.system('ip addr add 10.9.0.1/24 dev tap0; ip link set tap0 up; ip link set lo up')
t2=os.open('/dev/net/tun',os.O_RDWR); fcntl.ioctl(t2,0x400454ca,struct.pack('16sH',b'tap1',0x1002))
open('ready','w').close()
buf=b''; q=[]; n=0; st=[0,0,0,0]
def out(d,f):
    if d==0: os.write(tap,f)
    else: os.write(t2,f)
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
    r,_,_=select.select([tap,t2],[],[],t)
    while q and q[0][0]<=time.time():
        _,_,d,f=heapq.heappop(q); out(d,f)
    if tap in r: pas(1,os.read(tap,2000))
    if t2 in r: pas(0,os.read(t2,2000))
    if os.path.exists('stop'): break
print('relay: frames %d lost %d repeated %d late %d'%tuple(st),flush=True)
