import socket,struct,sys,time
# foreign.py PORT: the other end of a network cable, on which others talk to each other
def ip(src,dst,data):
    u=struct.pack(">HHHH",1111,9999,8+len(data),0)+data
    h=struct.pack(">BBHHHBBH4s4s",0x45,0,20+len(u),1,0,64,17,0,socket.inet_aton(src),socket.inet_aton(dst))
    s=sum(struct.unpack(">10H",h)); s=(s&0xffff)+(s>>16); s=(s&0xffff)+(s>>16)
    return h[:10]+struct.pack(">H",s^0xffff)+h[12:]+u
A=bytes.fromhex("5254000a0a0a"); B=bytes.fromhex("5254000b0b0b"); ALL=b"\xff"*6; G=bytes.fromhex("01005e7f0102"); G2=bytes.fromhex("01005e010203")
def frame(d,data): return (d+A+b"\x08\x00"+data).ljust(60,b"\0")
frames=[frame(B,ip("10.9.0.1","10.9.0.2",b"for another")),frame(ALL,ip("10.9.0.1","255.255.255.255",b"for all")),frame(G,ip("10.9.0.1","239.255.1.2",b"for a group"))]
l=socket.create_server(("127.0.0.1",int(sys.argv[1]))); l.settimeout(60); c,_=l.accept(); c.setblocking(False)
while True:
    for f in frames:
        try: c.sendall(struct.pack(">I",len(f))+f)
        except BlockingIOError: pass
        except OSError: sys.exit()
    try:
        while True:
            if not c.recv(65536): sys.exit()
    except BlockingIOError: pass
    except OSError: sys.exit()
    time.sleep(0.05)
