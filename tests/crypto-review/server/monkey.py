import asyncio,random,sys,ssl,os,base64,struct,time
P=int(sys.argv[1]); SEC=float(sys.argv[2]); TLS=len(sys.argv)>3; R=random.Random(int(sys.argv[4]) if len(sys.argv)>4 else 1)
ctx=ssl.create_default_context(cafile=sys.argv[3]) if TLS else None
stats={}; wrong=[]
def n(k): stats[k]=stats.get(k,0)+1
async def answer(r):
    h=await asyncio.wait_for(r.readuntil(b'\r\n\r\n'),6); st=int(h.split()[1]); l=h.lower(); body=b''
    if b'transfer-encoding: chunked' in l:
        while True:
            s=int(await asyncio.wait_for(r.readline(),6),16); d=await r.readexactly(s+2)
            if s==0: break
            body+=d[:-2]
    elif b'content-length:' in l: body=await r.readexactly(int(l.split(b'content-length:')[1].split()[0]))
    return st,body,b'connection: close' in l
async def one(i):
    try: r,w=await asyncio.open_connection('localhost' if TLS else '127.0.0.1',P,ssl=ctx)
    except OSError as e: n('no connection '+type(e).__name__); return
    try:
        if R.random()<.15:
            k=base64.b64encode(os.urandom(16)).decode(); me=f'w{i}'
            early=R.random()<.5
            def fr(t): m=os.urandom(4); b=t.encode(); return bytes([0x81,0x80|len(b)])+m+bytes(c^m[j%4] for j,c in enumerate(b))
            q=(f'GET /id/{me}p HTTP/1.1\r\nHost: a\r\n\r\n' if R.random()<.3 else '')
            up=f'GET /ws/{me} HTTP/1.1\r\nHost: a\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Key: {k}\r\n\r\n'
            w.write(q.encode()+up.encode()+(fr('early') if early else b'')); await w.drain()
            if q:
                st,b,_=await answer(r)
                if b!=(me+'p').encode(): wrong.append((me,b))
            h=await asyncio.wait_for(r.readuntil(b'\r\n\r\n'),6)
            if b' 101 ' not in h: wrong.append(('ws',h[:40])); return
            async def m(want):
                a=await asyncio.wait_for(r.readexactly(2),6); d=await r.readexactly(a[1]&127)
                if d.decode()!=want: wrong.append((want,d))
            if early: await m(me+':early')
            for j in range(R.randrange(4)): w.write(fr(f'm{j}')); await m(f'{me}:m{j}')
            n('ws'); 
            if R.random()<.5: w.transport.abort()
            return
        for turn in range(R.randrange(1,4)):
            batch=[]
            for j in range(R.choice([1,1,1,2,5])):
                me=f'{i}.{turn}.{j}'; k=R.choice(['id','id','wait','wait','pieces','later','fail','broken','big','slow'])
                p={'id':f'/id/{me}','wait':f'/wait/{R.choice([0,1,5,30])}/{me}','pieces':f'/pieces/{R.randrange(30)}/{me}','later':f'/later/{me}','fail':f'/fail/{me}','broken':f'/broken/{me}','big':f'/big/{me}','slow':f'/wait/2500/{me}'}[k]
                if k in('big','slow') and R.random()<.7: k,p='id',f'/id/{me}'
                batch.append((k,me,p))
            last=R.random()<.3
            raw=b''.join(f'GET {p} HTTP/1.1\r\nHost: a\r\n{"Connection: close"+chr(13)+chr(10) if last and x==len(batch)-1 else ""}\r\n'.encode() for x,(k,me,p) in enumerate(batch))
            w.write(raw); 
            if R.random()<.15: await asyncio.sleep(R.random()*.03); w.transport.abort(); n('left'); return
            for k,me,p in batch:
                try: st,b,close=await answer(r)
                except (asyncio.IncompleteReadError,ConnectionError,ValueError) as e:
                    n(k+' cut'); 
                    if k!='broken': wrong.append((k,me,'cut',repr(e)[:60]))
                    return
                want={'id':me,'wait':me,'later':me}.get(k)
                if k=='slow':
                    if st!=503: wrong.append((k,st,b[:40]))
                    n('503'); return
                if want and (st!=200 or b!=want.encode()): wrong.append((k,me,st,b[:60]))
                if k=='pieces' and b.replace(f'[{me}]'.encode(),b'')!=b'': wrong.append((k,me,b[:60]))
                if k=='fail' and st!=500: wrong.append((k,st))
                if k=='broken': wrong.append((k,'whole'))
                if k=='big' and len(b)!=10000000: wrong.append((k,len(b)))
                n(k)
                if close: return
    except asyncio.TimeoutError: wrong.append(('no answer in 6 s',i))
    except (ConnectionError,asyncio.IncompleteReadError,ssl.SSLError) as e: wrong.append((type(e).__name__,i))
    finally:
        try: w.close()
        except Exception: pass
async def main():
    end=time.time()+SEC; i=0; run=set()
    while time.time()<end:
        while len(run)<60: i+=1; t=asyncio.create_task(one(i)); run.add(t); t.add_done_callback(run.discard)
        await asyncio.sleep(.002)
    if run: await asyncio.wait(run,timeout=12)
    await asyncio.sleep(2)
    r,w=await asyncio.open_connection('localhost' if TLS else '127.0.0.1',P,ssl=ctx); w.write(b'GET /live HTTP/1.1\r\nHost: a\r\nConnection: close\r\n\r\n')
    print('left at the end',(await answer(r))[1]); print(i,'connections',dict(sorted(stats.items()))); print(len(wrong),'wrong',wrong[:12])
asyncio.run(main())
