import subprocess,random,sys,re
r=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); show=int(sys.argv[3])
def item():
    k=r.random()
    n=lambda a,b:r.randint(a,b)
    y=lambda: r.choice([str(n(1971,2100)),'%02d'%n(0,99)])
    mon=lambda: r.choice(['jan','February','Mar','apr','May','june','JUL','Aug.','sept','Oct','november','Dec'])
    wd=lambda: r.choice(['mon','Tuesday','tues','wed','thurs','Fri','sat','SUNDAY'])
    unit=lambda: r.choice(['year','years','month','months','week','weeks','day','days','hour','hours','min','minutes','sec','seconds','fortnight'])
    if k<.3:
        return r.choice([lambda:f"{n(1971,2100)}-{n(1,12):02}-{n(1,29):02}",lambda:f"{n(1,12)}/{n(1,28)}/{y()}",lambda:f"{n(1,12)}/{n(1,28)}",lambda:f"{n(1971,2100)}/{n(1,12)}/{n(1,28)}",lambda:f"{n(1,30)} {mon()}",lambda:f"{n(1,30)} {mon()} {y()}",lambda:f"{mon()} {n(1,30)}",lambda:f"{mon()} {n(1,30)}, {y()}",lambda:f"{mon()} {n(1,30)} {y()}",lambda:f"{n(1,30)}-{mon()}-{y()}",lambda:f"{n(1971,2100)}{n(1,12):02}{n(1,28):02}",lambda:f"{n(1971,2100)}-{n(1,12):02}-{n(1,28):02}T{n(0,23):02}:{n(0,59):02}"])()
    if k<.5:
        return r.choice([lambda:f"{n(0,23)}:{n(0,59):02}",lambda:f"{n(0,23):02}:{n(0,59):02}:{n(0,59):02}",lambda:f"{n(1,12)}:{n(0,59):02} {r.choice(['am','PM','a.m.'])}",lambda:f"{n(1,12)}{r.choice(['am',' pm'])}",lambda:f"{n(0,23):02}:{n(0,59):02}:{n(0,59):02}.{n(0,999)}",lambda:f"{n(0,23):02}{n(0,59):02}",lambda:f"{n(0,23)}"])()
    if k<.62: return r.choice(['UTC','Z','EST','CET','+0100','-05:00','UTC+2','GMT-3','+2','JST','b','PDT','EST DST','-0330'])
    if k<.75: return r.choice(['','','next ','last ','this ','third ','2 '])+wd()+r.choice(['',','])
    if k<.95: return r.choice([f"{n(0,40)} ",f"+{n(0,40)} ",f"-{n(0,40)} ",f"{n(0,9)}",'next ','last ','this ','fifth ','', '- 3 ','+ 2 '])+unit()+r.choice(['','',' ago'])
    return r.choice(['tomorrow','yesterday','today','now','(x)','x1','foo','2001','12','-',','])
bad=0; tz=['UTC','Europe/Berlin','America/New_York','Asia/Kolkata']; lax=0
for i in range(N):
    t=' '.join(item() for _ in range(r.choice([1,1,2,2,2,3])))
    if r.random()<.03: t=f'TZ="{r.choice(tz)}" '+t
    env={'PATH':'/usr/bin:/bin','LC_ALL':'C.UTF-8','TZ':r.choice(tz)}
    for k in range(3):
        o=[subprocess.run([e,'-d',t,'+%F %T %z'],capture_output=True,env=env,text=True) for e in ('/usr/bin/date','/tmp/ub/date')]
        g=[(x.returncode,x.stdout) for x in o]
        if g[0]==g[1]: break
    else:
        if g[0][0]==1 and g[1][0]==0:
            lax+=1
            if '-l' in sys.argv: print('lax',repr(t),g[1][1].strip())
            continue
        bad+=1
        if bad<=show: print(env['TZ'],repr(t),g[0][1].strip() or 'invalid',' | ',g[1][1].strip() or o[1].stderr.strip())
print(N,'differ',bad,'only ours accepts',lax)
