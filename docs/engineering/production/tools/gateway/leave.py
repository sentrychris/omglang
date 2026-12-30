import socket,time,threading,sys
# visitors who ask and leave before the answer comes, or in the middle of the request
def one(i):
    for k in range(40):
        s=socket.create_connection(('127.0.0.1',18600)); 
        if k%3==0: s.sendall(b'GET /product/5?delay=300 HTTP/1.1\r\nHost: x\r\n\r\n'); time.sleep(0.02)
        elif k%3==1: s.sendall(b'GET /product/5?delay=300 HTTP/1.1\r\nHo')
        else: s.sendall(b'GET /product/5?delay=300 HTTP/1.1\r\nHost: x\r\n\r\n'); s.shutdown(socket.SHUT_WR); s.recv(10)
        s.close()
ts=[threading.Thread(target=one,args=(i,)) for i in range(50)]
[t.start() for t in ts]; [t.join() for t in ts]
