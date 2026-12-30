import sys,collections
c=collections.Counter(); ex={}
for l,o,g in zip(open(sys.argv[1]),open(sys.argv[2]),open(sys.argv[3])):
    p,t=l.rstrip('\n').split(' '); P=bytes.fromhex(p).decode(); T=bytes.fromhex(t).decode(); o=o.rstrip('\n'); g=g.rstrip('\n')
    if g.startswith('E') and o.startswith('E'):
        if not o.startswith('E ValueError: regex.compile'): k='KIND '+o[:60]
        else: k='both refuse'
    elif g.startswith('E'): k='OMG accepts: '+g.split(': ')[1][:40]
    elif o.startswith('E'): k='OMG refuses: '+o[27:].split(', at')[0][:50]
    else:
        out=[]
        for m in (g.split(';') if g else []):
            a=m.split(','); gs=[]
            for i in range(2,len(a),2): gs.append('-' if a[i]=='-' else T[int(a[i]):int(a[i+1])].encode().hex())
            out.append(a[0]+','+a[1]+':'+','.join(gs))
        k='same' if ';'.join(out)==o else 'DIFF'
    if k=='DIFF':
        q=[];last=None
        for m in (o.split(';') if o else []):
            x,y=m.split(':')[0].split(',')
            if not (x==y and x==last): q.append(m)
            last=y
        if ';'.join(out)==';'.join(q): k='same'
    c[k]+=1
    e=ex.setdefault(k,[]); e.append((len(P)+len(T),P,T,o,g))
for k,n in c.most_common():
    print(n,k)
    if k not in('same','both refuse'):
        for e in sorted(ex[k])[:3]: print('     ',repr(e[1:]))
import re
print('DIFF not of the kind (?s)*:',[e[1:] for e in ex.get('DIFF',[]) if not re.search(r'\(\?[a-zA-Z-]+\)[*+?{]',e[1])][:5])
d=ex.get('DIFF',[]); a=[e for e in d if re.search(r'\(\?[a-zA-Z-]+\)[*+?{]',e[1])]; b=[e for e in d if e not in a and '(?i' in e[1] and ('\u017f' in e[2] or '\u212a' in e[2])]
print('KINDS',len(d),len(a),len(b),[e[1:] for e in d if e not in a and e not in b][:5])
