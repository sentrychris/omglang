import random,json,sys,math,re,datetime as D,zoneinfo,time as T,os
R=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); out=[]
def ok(m,f,a,w): out.append(json.dumps({'m':m,'f':f,'a':a,'w':w},ensure_ascii=False))
def er(m,f,a,e): out.append(json.dumps({'m':m,'f':f,'a':a,'e':e},ensure_ascii=False))
A=['a','b','c','é','\n','1',' ','-','_','A']
def cls():
    neg=R.random()<.3; parts=[]; fs=[]
    for _ in range(R.randrange(1,4)):
        k=R.randrange(8)
        if k<4: c=R.choice(['a','b','é','1','_']); parts.append(c); fs.append(lambda x,c=c:x==c)
        elif k<6: lo,hi=sorted(R.sample('abc19',2)); parts.append(lo+'-'+hi); fs.append(lambda x,lo=lo,hi=hi:lo<=x<=hi)
        else:
            e=R.choice('dDwWsS'); parts.append('\\'+e); fs.append(lambda x,e=e:sh(e,x))
    if R.random()<.15: parts.append('-'); fs.append(lambda x:x=='-')
    return '['+('^' if neg else '')+''.join(parts)+']',(lambda x:any(f(x) for f in fs)!=neg)
def sh(e,x):
    r={'d':'0'<=x<='9','w':x.isascii() and (x.isalnum() or x=='_'),'s':x in ' \t\n\r\f\v'}[e.lower()]
    return r!=e.isupper()
def atom(d):
    k=R.randrange(12)
    if k<5:
        c=R.choice(A); return c,('c',lambda x,c=c:x==c)
    if k==5: return '.',('c',lambda x:x!='\n')
    if k==6: e=R.choice('dDwWsS'); return '\\'+e,('c',lambda x,e=e:sh(e,x))
    if k==7: p,f=cls(); return p,('c',f)
    if k==8: return R.choice([('^',('^',)),('$',('$',))])
    if d>3: return 'a',('c',lambda x:x=='a')
    p,n=alt(d+1); return '('+p+')',n
def quant(d):
    p,n=atom(d); q=R.choice(['','','','*','+','?']); 
    return p+q,(q,n) if q else n
def cat(d):
    k=[quant(d) for _ in range(R.choice([0,1,1,2,2,3]) if d else R.choice([1,2,3]))]; return ''.join(p for p,_ in k),('.',[n for _,n in k])
def alt(d):
    k=[cat(d) for _ in range(R.choice([1,1,1,2,3]))]; return '|'.join(p for p,_ in k),('|',[n for _,n in k])
def ends(n,s,I):
    t=n[0]
    if t=='c': return {i+1 for i in I if i<len(s) and n[1](s[i])}
    if t=='^': return {i for i in I if i==0}
    if t=='$': return {i for i in I if i==len(s)}
    if t=='.':
        for m in n[1]: I=ends(m,s,I)
        return I
    if t=='|': return set().union(*[ends(m,s,I) for m in n[1]])
    if t=='?': return I|ends(n[1],s,I)
    res=set(I) if t=='*' else ends(n[1],s,I)
    while True:
        m=res|ends(n[1],s,res)
        if m==res: return res
        res=m
def find(n,s,i0):
    for i in range(i0,len(s)+1):
        e=ends(n,s,{i})
        if e: return i,max(e)
for _ in range(N):
    p,n=alt(0); s=''.join(R.choice(A) for _ in range(R.randrange(9)))
    m=find(n,s,0); d=lambda m:{'start':m[0],'end':m[1],'text':s[m[0]:m[1]]}
    ok('regex','is_match',[p,s],m is not None); ok('regex','find',[p,s],d(m) if m else None)
    al=[]; i=0
    while i<=len(s):
        m=find(n,s,i)
        if not m: break
        al.append(m); i=m[1] if m[1]>m[0] else m[1]+1
    ok('regex','find_all',[p,s],[d(m) for m in al])
    r='<x>'; o='';l=0
    for a,b in al: o+=s[l:a]+r; l=b
    ok('regex','replace_all',[p,s,r],o+s[l:])
Z=sorted(zoneinfo.available_timezones()) if os.path.exists('/usr/share/zoneinfo') else ['UTC']
Z=[z for z in Z if '/' in z and not z.startswith(('Etc','System','posix','right'))]
EP=D.datetime(1970,1,1,tzinfo=D.timezone.utc)
for _ in range(N):
    z=R.choice(Z+['Europe/Berlin','America/New_York','Australia/Lord_Howe','Europe/Dublin','Africa/Casablanca']); ms=R.choice([R.randrange(1000000000000,2500000000000),R.randrange(0,4102444800000)])
    t=(EP+D.timedelta(milliseconds=ms)).astimezone(zoneinfo.ZoneInfo(z)); off=int(t.utcoffset().total_seconds())
    ok('time','format',[ms,'%Y-%m-%d %H:%M:%S %j %u %w %V %G %I %p %a %A %b %B %e %y',z],t.strftime('%Y-%m-%d %H:%M:%S %j %u %w %V %G %I %p %a %A %b %B %e %y'))
    ok('time','iso',[ms//1000*1000,z],t.replace(microsecond=0).isoformat()); ok('time','parse',[t.isoformat(timespec='milliseconds')],ms)
    ok('time','week_of',[ms,z],list(t.isocalendar()[:2])); ok('time','moment',[{'year':t.year,'month':t.month,'day':t.day,'hour':t.hour,'minute':t.minute,'second':t.second,'ms':t.microsecond//1000,'offset':off},z],ms)
    ok('time','date',[t.year,t.month,t.day,z],int(D.datetime(t.year,t.month,t.day,tzinfo=zoneinfo.ZoneInfo(z)).timestamp()*1000)) 
    d=D.date(1,1,1)+D.timedelta(days=R.randrange(3600000)); ok('time','days_of',[d.year,d.month,d.day],(d-D.date(1970,1,1)).days); ok('time','date_of',[(d-D.date(1970,1,1)).days],[d.year,d.month,d.day])
print('\n'.join(out))
