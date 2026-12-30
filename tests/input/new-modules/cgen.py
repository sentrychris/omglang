import random,json,sys
r=random.Random(int(sys.argv[1])); n=int(sys.argv[2])
bits=['"','""','a','b,','x',',','\n','\r\n','\r',' ','é','日',';','\t','"a"','"b,c"','"\r\n"','""""','\ufeff','1.5','\x00',"'", '\\"','\u2028','"é"']
for i in range(n):
    d=r.choice([',',',',',',';','\t','é',"'",' '])
    k=r.randrange(14)
    t=''.join(r.choice(bits) if r.random()<.8 else d for _ in range(k))
    if r.random()<.5:
        # mostly valid
        rows=[]
        for _ in range(r.randrange(5)):
            row=[]
            for _ in range(r.randrange(1,5)):
                f=''.join(r.choice(bits) for _ in range(r.randrange(4)))
                if any(c in f for c in '"\r\n'+d) or r.random()<.2: f='"'+f.replace('"','""')+'"'
                row.append(f)
            rows.append(d.join(row))
        t=r.choice(['\n','\r\n','\r']).join(rows)+r.choice(['','\n'])
    print(json.dumps([t,d]))
