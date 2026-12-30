import random,json,sys
R=random.Random(int(sys.argv[1]))
A=["a","B","z","0","80",":","/","//","?","#","[","]","@","%","%41","%zz","%2","&","=","+"," ","é",".","-","http:","https://","::1","[::1]","x.org","user:pw@","65535","65536","\t","\\","mailto:"]
for _ in range(int(sys.argv[2])):
    al=R.choice([A,A,["/",":","a","?"],["//","/","a","@",":","1"]])
    print(json.dumps("".join(R.choice(al) for _ in range(R.randrange(1,8))),ensure_ascii=False))
