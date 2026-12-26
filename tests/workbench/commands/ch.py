import subprocess,os,sys,random,shutil,tempfile
r=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); show=int(sys.argv[3])
root=tempfile.mkdtemp(prefix='ch'); env={'PATH':'/usr/bin:/bin','LC_ALL':'C.UTF-8'}
paths=['f',"g h",'lf','ln','d','ld','d/e','d/f','d/ld2','d/up','d/e/x','nofile','','./d/','ld/']
ow=[(r.choice([0,1,2,5,7,70000]),r.choice([0,1,2,7,70001])) for _ in range(12)]
def make(d):
    shutil.rmtree(d,ignore_errors=True); os.makedirs(d+'/d/e')
    for f in ['f','g h','d/f','d/e/x']: open(d+'/'+f,'w').close()
    for a,b in [('lf','f'),('ln','nope'),('ld','d'),('d/ld2','e'),('d/up','..')]: os.symlink(b,d+'/'+a)
    for i,p in enumerate(['f','g h','lf','ln','d','ld','d/e','d/f','d/ld2','d/up','d/e/x']): os.lchown(d+'/'+p,*ow[i])
def state(d):
    o={}
    for a,b,c in os.walk(d):
        for n in b+c:
            s=os.lstat(a+'/'+n); o[(a+'/'+n)[len(d):]]=(s.st_uid,s.st_gid)
    return o
bad=0
for i in range(N):
    w=r.choice(['chown','chown','chgrp']); a=[]
    for _ in range(r.randint(0,4)): a+=r.choice([['-R'],['-R'],['-v'],['-v'],['-c'],['-f'],['-h'],['-H'],['-L'],['-P'],['--dereference'],['--no-preserve-root']]+([['--from='+r.choice(['0','1','daemon:','5:7',':0',':bin','x'])]] if w=='chown' else []))
    if r.random()<.12: a+=['--reference='+r.choice(['f','lf','nofile'])]
    else: a+=[r.choice(['0','root','root:root','daemon:','1','1:1',':bin',':','','lp:7','70000','+5:+7','foo','foo:bar','1:bar','1:','daemon.bin','5.7','a.b',':70001','4294967295','4294967294','::','bin:'] if w=='chown' else ['0','bin','root','','7','+7','foo','1:2','70001'])]
    a+=r.sample(paths,r.choice([0,1,1,2,3]))
    res=[]
    for e in ['/usr/bin/','/tmp/ub/']:
        make(root+'/t')
        p=subprocess.run([e+w]+a,capture_output=True,env=env,cwd=root+'/t',timeout=10)
        res.append((p.returncode,sorted(p.stdout.split(b'\n')),bool(p.stderr),state(root+'/t'),p.stderr))
    g,o=res
    import re
    K=lambda x:(x[0],[l for l in x[1] if b"/" not in l and b'failed' not in l and b'group of' not in l and b'to :' not in l],x[2],x[3])
    if K(g)!=K(o):
        bad+=1
        if bad<=show:
            print('---',w,a)
            for x in res: print('  ',x[0],x[1],x[4])
            print('   state',{k:(g[3].get(k),o[3].get(k)) for k in g[3] if g[3].get(k)!=o[3].get(k)})
print('ch',N,bad); shutil.rmtree(root)
