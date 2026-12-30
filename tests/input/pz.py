import random,os,time,subprocess
R=random.Random(4)
def tm(lo,hi,plus=True):
    h=R.randrange(lo,hi+1); s=str(abs(h)) if h>=0 else '-'+str(-h)
    if plus and h>=0 and R.random()<.2: s='+'+s
    if R.random()<.4: s+=':%02d'%R.randrange(60)
    if ':' in s and R.random()<.2: s+=':%02d'%R.randrange(60)
    return s
def day():
    k=R.randrange(4)
    d='M%d.%d.%d'%(R.randrange(1,13),R.randrange(1,6),R.randrange(7)) if k<2 else 'J%d'%R.randrange(1,366) if k==2 else str(R.randrange(366))
    return d+('/'+tm(0,24) if R.random()<.5 else '')
def name(): return R.choice(['ABC','XYZT','<+03>','<-0330>'])
lines=[]
for _ in range(60000):
    r=name()+tm(-14,14)
    if R.random()<.8:
        r+=R.choice(['DEF','<+04>','QRSTU'])+(tm(-14,14) if R.random()<.3 else '')
        if 1: r+=','+day()+','+day()
    y=R.randrange(1971,2200); lines.append(r+' '+str((y-1970)*31556952+R.randrange(31556952)))
open('/tmp/w/pz.in','w').write('\n'.join(lines)+'\n')
o=subprocess.run(['/tmp/w/omg/bin/omg','/tmp/w/pz.omg','/tmp/w/pz.in'],capture_output=True,text=True).stdout.split('\n')
bad=0
for l,g in zip(lines,o):
    r,s=l.split(' '); os.environ['TZ']=r; time.tzset(); t=time.localtime(int(s)); w=f"{t.tm_gmtoff} {t.tm_zone}"
    if w!=g:
        bad+=1
        if bad<12: print(l,'glibc',w,'omg',g,time.gmtime(int(s))[:5])
print(len(lines),bad)
