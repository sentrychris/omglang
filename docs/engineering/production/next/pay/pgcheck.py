import subprocess,sys
def q(s): return [l.split('|') for l in subprocess.run(['psql','-h','127.0.0.1','-U','shop','shop','-At','-c',s],capture_output=True,text=True,env={'PGPASSWORD':'secret word','PATH':'/usr/bin'}).stdout.split('\n') if l]
orders={r[0] for r in q('select id from orders')}; notes={r[0] for r in q('select id from notes')}; lines={r[0]:int(r[1]) for r in q('select id,count(*) from lines group by id')}
bad={'promised and not there':0,'refused and there':0,'unknown and there':0}
for f in sys.argv[1:]:
    for l in open(f):
        k,i,s=l.split(); s=int(s)
        if k=='health': continue
        there= i in (notes if k=='note' else orders)
        if s==200 and not there: bad['promised and not there']+=1
        if s not in (200,0) and there: bad['refused and there']+=1; print(l.strip()) if bad['refused and there']<4 else 0
        if s==0 and there: bad['unknown and there']+=1
half=sum(1 for i in orders if lines.get(i)!=3)+sum(1 for i in lines if i not in orders)
print(bad,'half',half,'orders',len(orders),'notes',len(notes),'account fits',int(q('select cents from account')[0][0])==5*len(orders), 'left open', q("select count(*) from pg_stat_activity where state like 'idle in%'")[0][0])
