import json,sys
n=bad=0
for s,c,o in zip(open(f's{sys.argv[1]}.txt'),open(f'c{sys.argv[1]}.txt'),open(f'o{sys.argv[1]}.txt')):
    s=json.loads(s);c=json.loads(c);o=json.loads(o);n+=1
    def f(x): return [sorted(set(x[0])) if x[0] else x[0],sorted(set(x[1]))]
    c,o=f(c),f(o); copies=any(q[0] in('copy','clone') for q in s['ops'])
    for x in (c,o):
        if x[0]: x[0]=[l for l in x[0] if " | #document | " not in l and not (copies and l.startswith("in box"))]
    if c!=o:
        bad+=1
        if bad<=int(sys.argv[2] if len(sys.argv)>2 else 6):
            print('---',n-1,s['head']); print('  ',s['body'][:1500]);
            for i in(0,1):
                a,b=c[i] or [],o[i] or []
                if (c[i] is None)!=(o[i] is None): print('   ran:',c[i] is not None,o[i] is not None)
                print('   C only',[x for x in a if x not in b],'\n   O only',[x for x in b if x not in a])
print(n,'pages',bad,'differ')
