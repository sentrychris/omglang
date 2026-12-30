import random,json,sys
R=random.Random(int(sys.argv[1]))
A=["a","b",".","..","/","//","é","ab.c",".x","\\","C:","c","😀"]; M=["a","b","c","é","*","?","[","]","!","-","[a-c]","[!a]","z","[]","]a]","[!]a]","*a"]; N=["a","b","c","é","z","]","[","-","!","é","ab"]
for _ in range(int(sys.argv[2])):
    if R.random()<.5:
        A_=A if R.random()<.3 else A[:9]
        print(json.dumps(["".join(R.choice(A_) for _ in range(R.randrange(7))),"".join(R.choice(A_) for _ in range(R.randrange(5)))],ensure_ascii=False))
    else: print(json.dumps(["".join(R.choice(N) for _ in range(R.randrange(6))),"".join(R.choice(M) for _ in range(R.randrange(6)))],ensure_ascii=False))
