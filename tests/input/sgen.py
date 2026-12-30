import random,json,sys
r=random.Random(int(sys.argv[1])); N=int(sys.argv[2])
A=["a","b","ab","A","B","é","É","Σ","σ","ς","ß","İ","'",".","\u0301","😀","𐐀","ﬁ"," ","\n","\r","\r\n","\t","\v","\f","\x85","\u2028","0","1","9","-","+","_","x","e","inf","nan","0x","F","ǆ","ǅ","ͅ","ᾳ","\u00ad","٣","\u00a0"]
def s(k): return "".join(r.choice(al) for _ in range(r.randint(0,k)))
for _ in range(N):
    al=r.choice([A,r.sample(A,4),r.sample(A,2),["0","1","9","-","+",".","e"," "]])
    t=r.choice([s(2),s(1),s(3)])
    print(json.dumps([s(r.choice([3,8,20])),t,s(2),r.randint(-1,9)],ensure_ascii=False))
