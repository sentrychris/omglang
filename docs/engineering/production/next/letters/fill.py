import sqlite3,random,sys
c=sqlite3.connect(sys.argv[1]); r=random.Random(3)
c.executescript("create table letters(id integer primary key, person text, address text, state text default 'waiting', tries integer default 0, due_ms integer default 0, said text); create table lines(letter integer, name text, cents integer); create index li on lines(letter);")
names=['Bob Müller','Zoë "Z" O’Hara','李小龙','A, B & <C>','Çağla Şahin','x'*90,'Ann.','=?utf-8?q?trick?=']
for i in range(1,2001):
    c.execute('insert into letters(id,person,address) values(?,?,?)',(i,r.choice(names),('nobody' if i%50==0 else 'p%d'%i)+'@example.org'))
    for k in range(r.randint(1,4)): c.execute('insert into lines values(?,?,?)',(i,r.choice(['Käse','Tea; green','"Cup"','.dot','<b>'])+str(k),r.randint(1,99999)))
c.commit()
