import sqlite3,json,sys,collections
c=sqlite3.connect('l.db'); st={i:(s,p,a) for i,s,p,a in c.execute('select id,state,person,address from letters')}
got=collections.Counter(); yes=collections.Counter(); wrong=0
for l in open('mails.txt'):
    m=json.loads(l); i=int(m['id'][5:].split('@')[0]); got[i]+=1; yes[i]+=m['yes']
    rows=list(c.execute('select name,cents from lines where letter=? order by name',(i,))); total='%d.%02d'%divmod(sum(r[1] for r in rows),100)
    ok = st[i][1] in m['text'] and total+' €' in m['text'] and m['subject']=='Your bill №%d'%i and st[i][2] in m['to'] and total in m['html'] and m['files'][0][0]=='bill %d.csv'%i
    wrong+= not ok
    if not ok and wrong<3: print(m, rows)
n=collections.Counter(s for s,_,_ in st.values()); print(dict(n))
print('arrived twice:',sum(v>1 for v in got.values()),' said sent and not there:',sum(1 for i,(s,_,_) in st.items() if s=='sent' and not got[i]),' there although refused or given up:',sum(1 for i,(s,_,_) in st.items() if s in('refused','given up') and got[i]),' unsure that arrived / did not:',sum(1 for i,(s,_,_) in st.items() if s=='unsure' and got[i]),sum(1 for i,(s,_,_) in st.items() if s=='unsure' and not got[i]),' contents wrong:',wrong)
