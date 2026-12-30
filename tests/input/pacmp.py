import sys,json,collections,posixpath as P,pathlib,fnmatch,re
c=collections.Counter(); ex={}
def note(k,*a): c[k]+=1; ex.setdefault(k,[]).append(a)
def norm(s):
    r=P.normpath(s); return '/'+r.lstrip('/') if r.startswith('/') else r
for l,o in zip(open(sys.argv[1]),open(sys.argv[2])):
    a,b=json.loads(l); r=json.loads(o)
    if r[10]!=bool(re.compile(fnmatch.translate(b),0).match(a)): note('matches',a,b,r[10])
    if '\\' in a+b or ':' in a+b: continue
    j='' if a+b=='' else norm(b) if a=='' or b.startswith('/') else norm(a) if b=='' else norm(a+'/'+b)
    if r[0]!=norm(a): note('normalize',a,r[0],norm(a))
    if r[1]!=j: note('join',a,b,r[1],j)
    t=a.rstrip('/'); name=t.rsplit('/',1)[-1]
    if r[3]!=name: note('basename',a,r[3],name)
    d=(('/' if a.startswith('/') else '.') if '/' not in t.lstrip('/') else ('/' if a.startswith('/') else '')+t.lstrip('/').rsplit('/',1)[0].rstrip('/'))
    if r[2]!=d and a: note('dirname',a,r[2],d)
    if a and norm(r[2])!=norm(str(pathlib.PurePosixPath(a).parent)) and name!='.' and '/.' not in t: note('dirname pathlib',a,r[2])
    e=P.splitext(name)[1]
    if r[4]!=e: note('ext',a,r[4],e)
    if r[5]+r[4]!=r[3]: note('stem',a,r[5],r[4])
    if r[7]!=a.startswith('/'): note('abs',a)
    if r[6]!=(['/'] if a.startswith('/') else [])+[x for x in a.split('/') if x]: note('parts',a,r[6])
print(dict(c))
for k in ex:
    print(k)
    for e in sorted(ex[k],key=lambda e:len(e[0])+len(e[1]))[:8]: print('    ',*map(repr,e))
