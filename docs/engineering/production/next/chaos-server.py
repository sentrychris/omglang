import socket,threading,time,gzip,os
H=b'HTTP/1.1 200 OK\r\n'
big=gzip.compress(b'\0'*50_000_000)
def slow(c,data,n=1,d=.02):
    for i in range(0,len(data),n): c.sendall(data[i:i+n]); time.sleep(d)
W={
'fine':lambda c:c.sendall(H+b'Content-Length: 4\r\n\r\nfine'),
'nothing':lambda c:None,
'reset':lambda c:c.setsockopt(socket.SOL_SOCKET,socket.SO_LINGER,b'\1\0\0\0\0\0\0\0'),
'halfhead':lambda c:c.sendall(b'HTTP/1.1 200 OK\r\nContent-Le'),
'short':lambda c:c.sendall(H+b'Content-Length: 100\r\n\r\nonly this'),
'nolength':lambda c:c.sendall(H+b'\r\nuntil the end'),
'chunkcut':lambda c:c.sendall(H+b'Transfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n5\r\nhe'),
'chunkbad':lambda c:c.sendall(H+b'Transfer-Encoding: chunked\r\n\r\nzz\r\nhello\r\n0\r\n\r\n'),
'chunkhuge':lambda c:c.sendall(H+b'Transfer-Encoding: chunked\r\n\r\nffffffffffffffffff\r\nhello'),
'chunkneg':lambda c:c.sendall(H+b'Transfer-Encoding: chunked\r\n\r\n-5\r\nhello\r\n0\r\n\r\n'),
'nolast':lambda c:c.sendall(H+b'Transfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n'),
'gzipcut':lambda c:c.sendall(H+b'Content-Encoding: gzip\r\nContent-Length: 10\r\n\r\n'+gzip.compress(b'hello'*100)[:10]),
'gzipbad':lambda c:c.sendall(H+b'Content-Encoding: gzip\r\nContent-Length: 5\r\n\r\nhello'),
'bomb':lambda c:c.sendall(H+b'Content-Encoding: gzip\r\nContent-Length: %d\r\n\r\n'%len(big)+big),
'twolengths':lambda c:c.sendall(H+b'Content-Length: 4\r\nContent-Length: 5\r\n\r\nfine!'),
'neglength':lambda c:c.sendall(H+b'Content-Length: -4\r\n\r\nfine'),
'hugelength':lambda c:c.sendall(H+b'Content-Length: 99999999999999999999999\r\n\r\nfine'),
'notalength':lambda c:c.sendall(H+b'Content-Length: four\r\n\r\nfine'),
'nohttp':lambda c:c.sendall(b'SSH-2.0-OpenSSH_9.6\r\n'),
'badstatus':lambda c:c.sendall(b'HTTP/1.1 abc OK\r\nContent-Length: 0\r\n\r\n'),
'status99':lambda c:c.sendall(b'HTTP/1.1 99 x\r\nContent-Length: 0\r\n\r\n'),
'http2':lambda c:c.sendall(b'HTTP/2 200\r\nContent-Length: 0\r\n\r\n'),
'manyheads':lambda c:[c.sendall(b'X-%d: %s\r\n'%(i,b'a'*1000)) for i in [0]] and c.sendall(H) or [c.sendall(b'X-%d: %s\r\n'%(i,b'a'*1000)) for i in range(100000)],
'longline':lambda c:c.sendall(H+b'X: '+b'a'*50_000_000),
'endless':lambda c:[c.sendall(b'x'*65536) for _ in iter(int,1)] if not c.sendall(H+b'\r\n') else 0,
'loop':lambda c:c.sendall(b'HTTP/1.1 302 F\r\nLocation: /loop\r\nContent-Length: 0\r\n\r\n'),
'badredirect':lambda c:c.sendall(b'HTTP/1.1 302 F\r\nLocation: http://[::1\r\nContent-Length: 0\r\n\r\n'),
'fileredirect':lambda c:c.sendall(b'HTTP/1.1 302 F\r\nLocation: file:///etc/passwd\r\nContent-Length: 0\r\n\r\n'),
'noredirect':lambda c:c.sendall(b'HTTP/1.1 302 F\r\nContent-Length: 0\r\n\r\n'),
'continue':lambda c:c.sendall(b'HTTP/1.1 100 Continue\r\n\r\n'+H+b'Content-Length: 4\r\n\r\nfine'),
'continues':lambda c:[c.sendall(b'HTTP/1.1 100 Continue\r\n\r\n') for _ in range(200000)],
'nocontent':lambda c:c.sendall(b'HTTP/1.1 204 No\r\nContent-Length: 10\r\n\r\n'),
'space':lambda c:c.sendall(H+b'Content-Length : 4\r\n\r\nfine'),
'fold':lambda c:c.sendall(H+b'X: a\r\n b\r\nContent-Length: 4\r\n\r\nfine'),
'onlylf':lambda c:c.sendall(b'HTTP/1.1 200 OK\nContent-Length: 4\n\nfine'),
'nul':lambda c:c.sendall(H+b'X: a\0b\r\nContent-Length: 4\r\n\r\nfine'),
'latin':lambda c:c.sendall(H+b'X: \xe4\r\nContent-Type: text/plain; charset=latin1\r\nContent-Length: 1\r\n\r\n\xe4'),
'extra':lambda c:c.sendall(H+b'Content-Length: 4\r\n\r\nfineHTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nevil'),
'drip':lambda c:slow(c,H+b'Content-Length: 1000\r\n\r\n'+b'x'*1000,1,.05),
'silent':lambda c:time.sleep(30),
}
def one(c):
    try:
        b=b''
        while True:
            while b'\r\n\r\n' not in b:
                d=c.recv(65536)
                if not d: return
                b+=d
            path=b.split(b' ')[1][1:].decode(); b=b.split(b'\r\n\r\n',1)[1]
            W[path](c)
            if path not in('fine','loop','extra','continue'): return
    except (OSError,KeyError): pass
    finally: c.close()
s=socket.create_server(('127.0.0.1',8600)); 
open('names','w').write('\n'.join(W))
while True:
    c,_=s.accept(); threading.Thread(target=one,args=(c,),daemon=True).start()
