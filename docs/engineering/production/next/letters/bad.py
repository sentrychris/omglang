# A mail server that is as real ones are on a bad day. Each mail that it has taken is a line of the file: id, whether it said yes.
import sys,ssl,socket,threading,random,base64,email,email.policy,json
port,cert,key,out=int(sys.argv[1]),sys.argv[2],sys.argv[3],open(sys.argv[4],'a')
ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); ctx.load_cert_chain(cert,key); lock=threading.Lock(); r=random.Random(7)
def talk(s):
    try:
        s=ctx.wrap_socket(s,server_side=True); f=s.makefile('rwb')
        def say(t): f.write((t+'\r\n').encode()); f.flush()
        if r.random()<0.05: say('421 too many connections'); return
        say('220 bad.example ESMTP'); n=0; known=False
        while True:
            l=f.readline().decode().rstrip('\r\n')
            if not l: return
            w=l.split(' ')[0].upper()
            if w=='EHLO': f.write(b'250-bad.example\r\n250-SIZE 30000000\r\n250-8BITMIME\r\n250 AUTH PLAIN LOGIN\r\n'); f.flush()
            elif w=='AUTH':
                known = base64.b64decode(l.split(' ')[2])==b'\0shop\0secret'; say('235 fine' if known else '535 wrong')
            elif w=='MAIL': say('250 ok' if known else '530 who are you')
            elif w=='RCPT':
                x=r.random()
                if 'nobody' in l: say('550 5.1.1 no such person')
                elif x<0.10: say('451 4.7.1 later, please')
                elif x<0.12: return
                else: say('250 ok')
            elif w=='DATA':
                say('354 go on'); d=b''
                while True:
                    x=f.readline()
                    if not x: return
                    if x==b'.\r\n': break
                    d+=x[1:] if x.startswith(b'.') else x
                m=email.message_from_bytes(d,policy=email.policy.default); x=r.random()
                if x<0.05: say('452 4.3.1 the disk is full'); continue
                files=[(a.get_filename(),a.get_content()) for a in m.iter_attachments()]
                line=json.dumps({'id':m['message-id'].strip('<>'),'to':str(m['to']),'subject':str(m['subject']),'text':m.get_body(('plain',)).get_content(),'html':m.get_body(('html',)).get_content(),'files':files,'yes':x>=0.08})
                with lock: out.write(line+'\n'); out.flush()
                if x<0.08: return                          # taken, but the word yes never arrives
                say('250 2.0.0 taken as %d'%r.randint(1,10**9)); n+=1
                if n>=40: say('421 enough for one connection'); return
            elif w=='RSET' or w=='NOOP': say('250 ok')
            elif w=='QUIT': say('221 bye'); return
            else: say('500 what?')
    except (OSError,ValueError) as e: pass
    finally:
        try: s.close()
        except OSError: pass
L=socket.create_server(('127.0.0.1',port),backlog=50)
while True: threading.Thread(target=talk,args=(L.accept()[0],),daemon=True).start()
