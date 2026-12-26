# listen.py PORT SECONDS: say what comes over the air, acknowledge everything
import socket,struct,sys,time
s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(('127.0.0.1',int(sys.argv[1]))); s.listen(1)
s.settimeout(40); c,_=s.accept(); c.settimeout(1); end=time.time()+float(sys.argv[2]); b=b''; n=0
while time.time()<end:
    try: r=c.recv(65536)
    except socket.timeout: continue
    if not r: break
    b+=r
    while len(b)>=4 and len(b)>=4+struct.unpack('<I',b[:4])[0]:
        l=struct.unpack('<I',b[:4])[0]; m=b[4:4+l]; b=b[4+l:]
        if m[0]==1:
            i,f,rate,sig=struct.unpack('<IHBb',m[1:9]); n+=1
            if n<=3: print(i,f,rate,sig,len(m)-9,m[9:].hex())
            c.sendall(struct.pack('<IBIB',6,2,i,1))
print(n,'frames')
