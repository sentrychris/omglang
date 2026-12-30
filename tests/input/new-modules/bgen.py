import random,json,sys,base64
r=random.Random(int(sys.argv[1]))
for i in range(int(sys.argv[2])):
    b=bytes(r.choice([r.randrange(256),0,1,255]) for _ in range(r.randrange(20)))
    k=r.randrange(4)
    if k==0:
        s=base64.b64encode(b).decode()
        for _ in range(r.randrange(4)):
            p=r.randrange(len(s)+1); s=s[:p]+r.choice(['','=','==',' ','\n','A','-','_','é','+','/','\x00','\r\n'])+s[p+r.randrange(2):]
        print(json.dumps(['b64d',s,0]))
    elif k==1:
        s=b.hex()
        for _ in range(r.randrange(3)):
            p=r.randrange(len(s)+1); s=s[:p]+r.choice(['','F','aB',' ','g','é','\x00',':','@','`','/','G'])+s[p+r.randrange(2):]
        print(json.dumps(['hexd',s,0]))
    elif k==2: print(json.dumps(['enc',b.hex(),[b[(p:=r.randrange(len(b)+1)):p+r.randrange(4)].hex(),r.randrange(-25,25),bytes([r.randrange(256) for _ in range(r.randrange(4))]).hex()]]))
    else: print(json.dumps(['num',b.hex(),r.randrange(-3,20)]))
