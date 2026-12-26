import sys
a=open(f'/tmp/w/inn/{sys.argv[1]}.a').read().split('\n'); b=open(f'/tmp/w/inn/{sys.argv[1]}.b').read().split('\n')
def cases(l):
    out=[]
    for x in l:
        if x[:1].isdigit(): out.append([x])
        elif x.startswith('   ') and out: out[-1].append(x)
    return out
A,B=cases(a),cases(b); bad=[(x,y) for x,y in zip(A,B) if x!=y]
print(f'{len(bad)} of {len(A)} / {len(B)} differ')
bad.sort(key=lambda t:len(t[0][0]))
for x,y in bad[:int(sys.argv[2])]:
    print(x[0])
    for p,q in zip(x,y):
        if p!=q: print('  C',p.strip()); print('  O',q.strip()); break
