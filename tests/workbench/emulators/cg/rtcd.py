# decode RTC transactions: command and bytes read, ref against ours
ops=[l.split() for l in open('rtc.ops')]; a=open('rtc.ref').read().split(); b=open('rtc.our').read().split()
i=0; t=None; out=[]
import collections
S=collections.Counter(); ex={}
def end():
    global t
    if t and len(t['c'])>=8:
        c=int(''.join(map(str,t['c'][:8])),2)
        if t['ra']:
            f=lambda l:' '.join('%02x'%sum(v<<k for k,v in enumerate(l[j:j+8])) for j in range(0,len(l),8))
            same=t['ra']==t['rb']; S[(hex(c),same)]+=1
            if not same: ex.setdefault(hex(c),(f(t['ra']),f(t['rb'])))
    t=None
for o in ops:
    r=None
    if o[0] in 'BHWRSGL': r=(a[i],b[i]); i+=1
    if o[0]=='h' and int(o[1],16)==0x80000c4:
        v=int(o[2],16)
        if t is None or v==1:
            end(); t={'c':[],'ra':[],'rb':[],'p':0}
        if v&1 and not t['p']&1 and v&4: 
            if len(t['c'])<8 and t['p']&4: t['c'].append((v>>1)&1)
        t['p']=v
    if o[0]=='S': t['ra'].append(int(r[0],16)>>1); t['rb'].append(int(r[1],16)>>1)
end()
for k in sorted(S): print(k,S[k],ex.get(k[0],'') if not k[1] else '')
