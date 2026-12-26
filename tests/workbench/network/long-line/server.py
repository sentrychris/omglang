import socket,threading
def one(c):
    n=int(c.recv(16).split()[0])
    if n>0:
        b=bytes(range(256))*256
        while n>0: c.sendall(b[:min(n,65536)]); n-=65536
        c.shutdown(1); c.recv(1)
    else:
        while c.recv(1<<20): pass
        c.sendall(b'!')
    c.close()
s=socket.socket(); s.setsockopt(1,2,1); s.bind(('10.9.0.1',9000)); s.listen(9)
while 1:
    c,_=s.accept(); threading.Thread(target=one,args=(c,),daemon=True).start()
