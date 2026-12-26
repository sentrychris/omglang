import sys,socket,struct,threading,select,selectors,asyncio,os,errno,time,json
H='127.0.0.1'
def err(f):
    try: return f()
    except OSError as e: return errno.errorcode.get(e.errno,e.errno)
def do_asyncio():
    async def main():
        async def h(r,w):
            while d:=await r.read(65536): w.write(d); await w.drain()
            w.close()
        s=await asyncio.start_server(h,H,0); p=s.sockets[0].getsockname()[1]
        async def one(i):
            r,w=await asyncio.open_connection(H,p); d=bytes([i%256])*(1000*(i%50+1))
            w.write(d); w.write_eof(); g=await r.read(); w.close(); return g==d
        print('ok',sum(await asyncio.gather(*[one(i) for i in range(200)])))
        p=await asyncio.create_subprocess_exec('cat',stdin=-1,stdout=-1); print((await p.communicate(b'through a child'))[0])
        l=asyncio.get_running_loop()
        class P(asyncio.DatagramProtocol):
            def __init__(s): s.f=l.create_future()
            def datagram_received(s,d,a): s.f.set_result(d)
        t,q=await l.create_datagram_endpoint(P,(H,0)); u,_=await l.create_datagram_endpoint(P,remote_addr=t.get_extra_info('sockname')); u.sendto(b'dgram'); print(await q.f)
    asyncio.run(main())
def do_threads():
    import socketserver
    class E(socketserver.StreamRequestHandler):
        def handle(s):
            for l in s.rfile: s.wfile.write(l.upper())
    class S(socketserver.ThreadingTCPServer): allow_reuse_address=True; daemon_threads=True; request_queue_size=50
    s=S((H,0),E); threading.Thread(target=s.serve_forever,daemon=True).start(); ok=[]
    def c(i):
        k=socket.create_connection(s.server_address); f=k.makefile('rwb')
        for j in range(20):
            f.write(b'line %d %d\n'%(i,j)); f.flush()
            if f.readline()==b'LINE %d %d\n'%(i,j): ok.append(1)
        k.close()
    t=[threading.Thread(target=c,args=(i,)) for i in range(40)]; [x.start() for x in t]; [x.join() for x in t]; print('ok',len(ok)); s.shutdown()
def do_selectors():
    for K in (selectors.EpollSelector,selectors.PollSelector):
        a,b=socket.socketpair(); s=K(); s.register(a,3); s.register(b,1); r=[(k.fileobj is a,e) for k,e in s.select(0)]; a.send(b'x'); r2=sorted((k.fileobj is a,e) for k,e in s.select(1)); b.close(); r3=[e for k,e in s.select(1) if k.fileobj is a]; print(K.__name__,r,r2,r3)
def do_udp():
    a=socket.socket(2,2); a.bind((H,0)); b=socket.socket(2,2); b.connect(a.getsockname()); b.send(b'1'); b.send(b''); b.send(b'x'*60000)
    print([len(a.recv(65536)) for _ in range(3)]); a.settimeout(0.05); print(err(lambda:a.recv(1)))
    b.sendmsg([b'ab',b'cd']); print(a.recvmsg(10)[0:1]); b.send(b'peek'); print(a.recv(2,socket.MSG_PEEK),a.recv(9,socket.MSG_TRUNC)); print(err(lambda:b.send(b'x'*70000)))
    a.setsockopt(0,8,1); b.send(b'i'); m=a.recvmsg(10,100); print(m[1][0][0:2],m[1][0][2][4:8]); a.close(); b.send(b'z'); time.sleep(.05); print(err(lambda:b.send(b'z')))
    s=socket.socket(10,2); s.bind(('::',0)); c=socket.socket(2,2); c.sendto(b'4',(H,s.getsockname()[1])); print(s.recvfrom(9)[1][0]); s.setsockopt(41,49,1); c.sendto(b'5',(H,s.getsockname()[1])); print(s.recvmsg(9,100)[1][0][0:2])
    s=socket.socket(2,2); s.setsockopt(1,29,1); s.bind((H,0)); c.sendto(b'time',s.getsockname()); m=s.recvmsg(9,100); print('stamp',[x[0:2] for x in m[1]]); s.setsockopt(1,35,1); c.sendto(b'time',s.getsockname()); m=s.recvmsg(9,100); print('stamp ns',[x[0:2] for x in m[1]])
OPT=[('SO_'+n,1,getattr(socket,'SO_'+n)) for n in 'TYPE ERROR DONTROUTE KEEPALIVE OOBINLINE PRIORITY LINGER REUSEADDR REUSEPORT PASSCRED PEERCRED RCVLOWAT SNDLOWAT ACCEPTCONN PROTOCOL DOMAIN MARK BINDTODEVICE INCOMING_CPU'.split() if hasattr(socket,'SO_'+n)]+[('BUSY_POLL',1,46),('MAX_PACING_RATE',1,47),('ZEROCOPY',1,60),('COOKIE',1,57),('TIMESTAMP',1,29),('RXQ_OVFL',1,40),('LOCK_FILTER',1,44),('ATTACH_FILTER',1,26),('MEMINFO',1,55),('INCOMING_NAPI_ID',1,56)]+[(n,6,getattr(socket,n)) for n in 'TCP_NODELAY TCP_MAXSEG TCP_CORK TCP_KEEPIDLE TCP_KEEPINTVL TCP_KEEPCNT TCP_SYNCNT TCP_LINGER2 TCP_DEFER_ACCEPT TCP_WINDOW_CLAMP TCP_QUICKACK TCP_CONGESTION TCP_USER_TIMEOUT TCP_FASTOPEN TCP_NOTSENT_LOWAT'.split()]+[('THIN_LINEAR',6,16),('THIN_DUPACK',6,17),('REPAIR',6,19),('TIMESTAMP',6,24),('SAVE_SYN',6,27),('ULP',6,31),('FASTOPEN_CONNECT',6,30),('INQ',6,36),('IP_TOS',0,1),('IP_TTL',0,2),('IP_MTU_DISCOVER',0,10),('IP_MTU',0,14),('IP_FREEBIND',0,15),('IP_TRANSPARENT',0,19),('IP_BIND_ADDRESS_NO_PORT',0,24),('IP_LOCAL_PORT_RANGE',0,51),('IP_RECVERR',0,11)]
def do_options():
    s=socket.socket(); s.bind((H,0)); s.listen(); c=socket.create_connection(s.getsockname()); a,_=s.accept()
    def g(k,l,o):
        try: v=k.getsockopt(l,o,64)
        except OSError as e: return errno.errorcode.get(e.errno,e.errno)
        return v.hex() if len(v)!=4 else struct.unpack('i',v)[0]
    r=[]
    for n,l,o in OPT:
        v=g(a,l,o)
        if n in ('COOKIE','MEMINFO','INCOMING_NAPI_ID','SO_INCOMING_CPU'): v=v if isinstance(v,str) and v[0]=='E' else 'something'
        t=err(lambda:a.setsockopt(l,o,1)); w=g(a,l,o)
        if n in ('COOKIE','MEMINFO','INCOMING_NAPI_ID','SO_INCOMING_CPU'): w=w if isinstance(w,str) and w[0]=='E' else 'something'
        r.append(f'{n} {v} set {t} then {w}')
    print('\n'.join(r))
def do_info():
    s=socket.socket(); s.bind((H,0)); s.listen(); c=socket.create_connection(s.getsockname()); a,_=s.accept(); c.sendall(b'x'*100000); n=0
    while n<100000: n+=len(a.recv(65536))
    i=c.getsockopt(6,11,256); print('length',len(i)); f=struct.unpack('8B24I',i[:104]); print('state',f[0],'ca',f[1],'options',f[5],'scale',f[6]); print('mss',f[10],f[11],'unacked',f[12],'lost',f[14],'retrans',f[15],'pmtu',f[22]); print('rtt sane',0<f[23]<100000)
    if len(i)>=168: q=struct.unpack('4Q',i[104:136]); print('acked',q[2],'received',q[3]); print('bytes a',struct.unpack('Q',a.getsockopt(6,11,256)[128:136]))
    l=s.getsockopt(6,11,256); print('listening',l[0],struct.unpack('I',l[24:28])[0],struct.unpack('I',l[32:36])[0]); print(c.getsockopt(6,13,16))
    print(err(lambda:c.setsockopt(6,13,b'reno')),c.getsockopt(6,13,16)); print(err(lambda:c.setsockopt(6,13,b'nothing')))
    import fcntl,array
    c.send(b'abc'); time.sleep(.05); b=array.array('i',[0]); fcntl.ioctl(a,0x541B,b); print('inq',b[0]); fcntl.ioctl(c,0x5411,b); print('outq',b[0]); print('at mark',err(lambda:fcntl.ioctl(a,0x8905,b)))
    c.send(b'!',socket.MSG_OOB); time.sleep(.05); print(select.select([a],[],[a],0)[2]==[a],err(lambda:a.recv(1,socket.MSG_OOB)),a.recv(10))
    c.shutdown(1); print(a.recv(5)); print(c.getsockopt(6,11,1)[0],a.getsockopt(6,11,1)[0])
def do_names():
    for n,f in (('localhost',0),('four.test',0),('six.test',0),('127.0.0.1',0),('::1',0),('nobody.test',0)):
        try: print(n,sorted({(x[0].value,x[4][0]) for x in socket.getaddrinfo(n,80,f,1)}))
        except socket.gaierror as e: print(n,'gaierror',e.errno)
    print(socket.gethostbyaddr('127.0.0.1')[0],socket.getservbyname('http') if os.path.exists('/etc/services') else 80); print([n for _,n in socket.if_nameindex()][0],socket.if_nametoindex('lo'))
def do_unix():
    p='/tmp/py.so'
    if os.path.exists(p): os.unlink(p)
    s=socket.socket(1,1); s.bind(p); s.listen(); c=socket.socket(1,1); c.connect(p); a,_=s.accept(); r,w=os.pipe(); socket.send_fds(c,[b'fd'],[w]); m,f,_,_=socket.recv_fds(a,9,2); os.write(f[0],b'through'); print(m,os.read(r,9)); print(struct.unpack('3i',a.getsockopt(1,17,12))[1:]); x=socket.socket(1,1); x.bind('\0abstract'); print(x.getsockname())
def do_fork():
    s=socket.socket(); s.bind((H,0)); s.listen(64); k=[]
    for i in range(4):
        q=os.fork()
        if q==0:
            for _ in range(25): a,_x=s.accept(); a.sendall(b'%d'%len(a.recv(100))); a.close()
            os._exit(0)
        k.append(q)
    ok=0
    for i in range(100): c=socket.create_connection(s.getsockname()); c.sendall(b'x'*(i%90+1)); ok+=c.recv(10)==b'%d'%(i%90+1); c.close()
    print('ok',ok,[os.waitpid(q,0)[1] for q in k])
def do_many():
    import resource; resource.setrlimit(7,(4096,4096))
    s=socket.socket(); s.bind((H,0)); s.listen(1000); c=[socket.create_connection(s.getsockname()) for i in range(1000)]; a=[s.accept()[0] for i in range(1000)]
    e=select.epoll(); m={x.fileno():x for x in a}; [e.register(x,select.EPOLLIN|select.EPOLLET) for x in a]; [x.send(b'hi') for x in c]; n=0
    while n<1000:
        for f,v in e.poll(5): m[f].recv(9); n+=1
    print('ok',n)
def do_errors():
    s=socket.socket(); print(err(lambda:s.connect((H,1)))); s=socket.socket(); print(err(lambda:s.bind(('9.9.9.9',0)))); s=socket.socket(); s.settimeout(0.3); print(type(err(lambda:s.getpeername()))); print(err(lambda:socket.socket(2,3,1)) if os.getuid() else 'root'); print(err(lambda:socket.socket(17,3,0x300).close())); print(err(lambda:socket.socket(16,3,0).close())); print(err(lambda:socket.socket(16,3,15).close())); print(err(lambda:socket.socket(2,3,255).close())); print(err(lambda:socket.socket(2,3,6).close())); print(err(lambda:socket.socket(2,1,132).close())); print(err(lambda:socket.socket(40,1,0).close())); print(err(lambda:socket.socket(38,5,0).close())); print(err(lambda:socket.socket(2,1,262).close())); print(err(lambda:socket.socket(2,2,136).close()))
    s=socket.socket(); s.bind((H,0)); s.listen(); c=socket.create_connection(s.getsockname()); a,_=s.accept(); a.close(); time.sleep(.05); print(c.recv(5)); c.send(b'x'); time.sleep(.05); print(err(lambda:c.send(b'x')))
def do_memcached():
    s=socket.create_connection((H,11211)); f=s.makefile('rwb')
    f.write(b'set a 0 0 5\r\nhello\r\nget a\r\n'); f.flush(); print([f.readline() for _ in range(4)]); d=b'v'*900000; f.write(b'set b 0 0 %d\r\n%s\r\nget b\r\n'%(len(d),d)); f.flush(); print(f.readline(),f.readline(),f.read(len(d))==d)
def do_iperf():
    try: j=json.loads(sys.stdin.read())
    except Exception as e: print('no answer',e); return
    if 'error' in j: print('error',j['error'])
    e=j.get('end',{}); s=e.get('sum_received') or e.get('sum') or {}; print('bits/s more than nothing',s.get('bits_per_second',0)>1e6)
    if 'speed' in os.environ.get('SAY',''): print('Mbit/s',round(s.get('bits_per_second',0)/1e6))
globals()['do_'+sys.argv[1]]()
