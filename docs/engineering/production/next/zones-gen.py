import random, zoneinfo, datetime as D
random.seed(11); U=D.timezone.utc; E=D.datetime(1970,1,1,tzinfo=U)
Z=sorted(z for z in zoneinfo.available_timezones() if z not in('localtime','Factory'))
ms=lambda t:(t-E)//D.timedelta(milliseconds=1)
q=open('q.txt','w'); a=open('a.txt','w')
for i in range(120000):
    z=random.choice(Z); T=zoneinfo.ZoneInfo(z); k=i%4
    if k==0:
        u=random.randrange(-2208988800,4102444800); l=(E+D.timedelta(seconds=u)).astimezone(T); o=l.utcoffset()
        q.write(f"at {z} {u*1000}\n"); a.write(f"{l:%Y-%m-%d %H:%M:%S} {int(o.total_seconds())} {l.tzname()} {l.isoweekday()%7} {l.isocalendar()[1]}\n")
    elif k==1:
        y=random.randrange(1950,2090); m=random.choice([3,4,9,10,11,random.randrange(1,13)]); d=random.randrange(1,29); h=random.choice([0,1,2,3,random.randrange(24)]); mi=random.choice([0,30,59])
        q.write(f"moment {z} {y} {m} {d} {h} {mi}\n"); a.write(f"{ms(D.datetime(y,m,d,h,mi,tzinfo=T).astimezone(U))}\n")
    elif k==2:
        u=random.randrange(0,2500000000); l=(E+D.timedelta(seconds=u)).astimezone(T); n=random.randrange(-400,400)
        r=(l.replace(tzinfo=None)+D.timedelta(days=n)).replace(tzinfo=T,fold=0); 
        q.write(f"add {z} {u*1000} {n}\n"); r1=ms(r.astimezone(U)); r2=ms(r.replace(fold=1).astimezone(U)); a.write(f"{r1} {r2}\n")
    else:
        # next 02:30 on the last Sunday of October or the second Sunday of March, both sides
        y=random.randrange(2007,2037); z=random.choice(['Europe/Berlin','America/New_York','Australia/Lord_Howe','America/Santiago','Africa/Casablanca','Asia/Tehran','Europe/Dublin','Pacific/Apia','America/Sao_Paulo','Africa/Cairo']); T=zoneinfo.ZoneInfo(z)
        d=D.date(y,1,1)+D.timedelta(days=random.randrange(365)); 
        q.write(f"moment {z} {y} {d.month} {d.day} 0 30\n"); a.write(f"{ms(D.datetime(y,d.month,d.day,0,30,tzinfo=T).astimezone(U))}\n")
