import sys,json,datetime as D,zoneinfo,collections,re
E=D.datetime(1970,1,1,tzinfo=D.timezone.utc)
def zone(z):
    m=re.fullmatch(r'([+-])(\d\d):?(\d\d)?',z)
    if m:
        s=(int(m[2])*3600+int(m[3] or 0)*60)*(1 if m[1]=='+' else -1); return D.timezone(D.timedelta(seconds=s),z)
    return zoneinfo.ZoneInfo(z)
c=collections.Counter(); ex={}
def note(k,*a): c[k]+=1; ex.setdefault(k,[]).append(a)
def msof(d): d=d.astimezone(D.timezone.utc)-E; return d.days*86400000+d.seconds*1000+d.microseconds//1000
def wall(d,z,fold=0):
    # gap: python takes offset before for fold=0
    return msof(d.replace(tzinfo=z,fold=fold))
def off(s,col):
    a=abs(s)//60; return f"{'-' if s<0 else '+'}{a//60:02}{col}{a%60:02}"
for l,o in zip(open(sys.argv[1]),open(sys.argv[2])):
    ms,zn,much=json.loads(l); r=json.loads(o); z=zone(zn)
    d=(E+D.timedelta(milliseconds=ms)).astimezone(z); s=int(d.utcoffset().total_seconds())
    y=f"{d.year:04}"
    L=[y,y[-2:]]+[d.strftime(x) for x in "%m %B %b %d %e %j %A %a %u %w %V %G %H %I %p %M %S".split()]
    L[13+0]=f"{d.isocalendar()[0]:04}"
    L+= [f"{d.microsecond//1000:03}",off(s,''),off(s,':'),d.tzname(),str(ms//1000),f"{y}-{d:%m-%d}",f"{d:%H:%M:%S}",f"{d:%H:%M}",f"{d:%m/%d}/{y[-2:]}",f"{d:%a %b %e %H:%M:%S} {y}","%",str(d.month),str(d.day),str(d.hour),str((d.hour+11)%12+1),str(d.timetuple().tm_yday),str(d.year%100)]
    if '|'.join(L)!=r[0]: note('format',l.strip(),[(a,b) for a,b in zip(L,r[0].split('|')) if a!=b])
    iso=f"{y}-{d:%m-%dT%H:%M:%S}"+(f".{d.microsecond//1000:03}" if ms%1000 else '')+('Z' if zn=='UTC' else off(s,':'))
    if iso!=r[1]: note('iso',l.strip(),iso,r[1])
    f=r[2]
    if f.get('offset')!=s: note('offset',l.strip(),s,f)
    if r[3]!=ms: note('moment(fields)',l.strip(),r[3])
    sub=s%60
    if r[4]!=ms and not sub: note('parse(iso)',l.strip(),r[4])
    if r[5]!=ms and not sub: note('parse_as',l.strip(),r[5])
    n=d.replace(tzinfo=None)
    w={wall(n,z,0)//1000,wall(n,z,1)//1000}
    if not isinstance(r[6],int) or r[6]//1000 not in w: note('parse_as j',l.strip(),r[6])
    # add
    if any(k in much for k in('years','months','weeks','days')):
        mo=n.year*12+n.month-1+much.get('years',0)*12+much.get('months',0); yy,mm=mo//12,mo%12+1
        try:
            last=(D.date(yy+(mm==12),mm%12+1,1)-D.date(yy,mm,1)).days
            q=n.replace(year=yy,month=mm,day=min(n.day,last))+D.timedelta(days=much.get('weeks',0)*7+much.get('days',0))
            want={wall(q,z,0),wall(q,z,1)}
        except (ValueError,OverflowError): want=None
    else: want={ms}
    if want is not None:
        ex_=much.get('hours',0)*3600000+much.get('minutes',0)*60000+much.get('seconds',0)*1000+much.get('ms',0)
        want={a+ex_ for a in want}
        if r[7] not in want: note('add',l.strip(),r[7],want)
    try:
        b=[n.replace(month=1,day=1,hour=0,minute=0,second=0,microsecond=0),n.replace(day=1,hour=0,minute=0,second=0,microsecond=0),(n-D.timedelta(days=n.weekday())).replace(hour=0,minute=0,second=0,microsecond=0),n.replace(hour=0,minute=0,second=0,microsecond=0)]
        for u,q,g in zip(['year','month','week','day'],b,r[8]):
            if g not in (wall(q,z,0),): note('start_of '+u,l.strip(),g,wall(q,z,0),wall(q,z,1))
    except OverflowError: pass
    if r[9]!=list(d.isocalendar()[:2]): note('week',l.strip(),r[9])
print(sum(1 for _ in open(sys.argv[1])),dict(c))
for k in ex:
    print(k)
    for e in ex[k][:4]: print('    ',*e)
