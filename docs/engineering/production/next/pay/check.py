import sqlite3,sys
c=sqlite3.connect(sys.argv[1]); print('integrity',c.execute('pragma integrity_check').fetchone()[0])
orders={r[0] for r in c.execute('select id from orders')}; notes={r[0] for r in c.execute('select id from notes')}
lines={}
for i,n in c.execute('select id,count(*) from lines group by id'): lines[i]=n
bad={'promised and not there':0,'refused and there':0,'unknown and there':0,'half':0}
for f in sys.argv[2:]:
    for l in open(f):
        k,i,s=l.split(); s=int(s)
        if k=='health': continue
        there= i in (notes if k=='note' else orders)
        if s==200 and not there: bad['promised and not there']+=1
        if s not in (200,0) and there: bad['refused and there']+=1
        if s==0 and there: bad['unknown and there']+=1
bad['half']=sum(1 for i in orders if lines.get(i)!=3)+sum(1 for i in lines if i not in orders)
print(bad,'orders',len(orders),'notes',len(notes),'account fits',c.execute('select cents from account').fetchone()[0]==5*len(orders))
