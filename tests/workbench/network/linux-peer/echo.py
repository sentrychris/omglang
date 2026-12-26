import socket,threading
l=socket.socket(); l.setsockopt(1,2,1); l.bind(('0.0.0.0',7)); l.listen(20)
def f(c):
    c.setsockopt(6,13,b'reno')
    while 1:
        b=c.recv(65536)
        if not b: break
        c.sendall(b)
    c.close()
while 1: threading.Thread(target=f,args=(l.accept()[0],),daemon=True).start()
