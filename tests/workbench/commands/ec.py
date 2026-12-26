import subprocess,os,sys,random,shutil,tempfile
r=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); which=sys.argv[3]
show=int(sys.argv[4]) if len(sys.argv)>4 else 5
def mode():
    if r.random()<.3: return oct(r.randrange(0,0o10000))[2:].zfill(r.choice([1,3,4,5]))
    def cl():
        s=''.join(r.choice('ugoa') for _ in range(r.choice([0,0,1,1,2])))
        for _ in range(r.choice([1,1,1,2])):
            s+=r.choice('+-=')
            k=r.random()
            if k<.7: s+=''.join(r.choice('rwxXst') for _ in range(r.randint(0,3)))
            elif k<.9: s+=r.choice('ugo')
            else: s+=oct(r.randrange(0,0o1000))[2:]
        return s
    return ','.join(cl() for _ in range(r.choice([1,1,1,2,3])))
def tree(d):
    os.makedirs(d+'/dir/sub'); open(d+'/f','w').close(); open(d+'/dir/x y','w').close(); open(d+"/dir/sub/it's",'w').close()
    os.symlink('../f',d+'/dir/l'); os.symlink('nowhere',d+'/dead'); os.symlink('dir',d+'/ld')
    for p,m in M.items(): os.chmod(d+'/'+p,m)
def snap(d):
    o={}
    for root,ds,fs in os.walk(d):
        for n in ds+fs:
            p=os.path.join(root,n); o[os.path.relpath(p,d)]=oct(os.lstat(p).st_mode)
    return o
def run(exe,args,cwd,inp=b'',env=None,um=0o22):
    try: p=subprocess.run([exe]+args,cwd=cwd,capture_output=True,input=inp,env=env,timeout=10,preexec_fn=lambda: os.umask(um))
    except subprocess.TimeoutExpired: return ('timeout',b'',b'')
    return p.returncode,p.stdout,p.stderr
bad=0
for i in range(N):
    if which=='chmod':
        M={p:r.choice([0o755,0o644,0o700,0o4755,0o2755,0o1777,r.randrange(0o10000)])|0o500 for p in ['f','dir','dir/sub','dir/x y',"dir/sub/it's"]}
        a=[]
        if r.random()<.4: a+=['-R']
        if r.random()<.6: a+=[r.choice(['-v','-c','-vf','-f'])]
        if r.random()<.1: a+=['--reference='+r.choice(['f','dir','ld','nofile'])]
        else:
            m=mode()
            a+=[m]
        a+=r.sample(['f','dir','ld','dead','nofile','dir/l','dir/x y'],r.randint(1,3))
        um=r.choice([0o22,0o2,0o77,0])
        res=[]
        for exe in ('/usr/bin/chmod','/tmp/ub/chmod'):
            d=tempfile.mkdtemp(prefix='ec'); tree(d)
            x=run(exe,a,d,um=um); s=snap(d); shutil.rmtree(d)
            res.append((x[0],sorted(x[1].split(b'\n')),s,bool(x[2]),x[2]))
        env=(oct(um),M)
    else:
        env={'PATH':'/usr/bin:/bin','A':'1','HOME':'/x','B':'b c'}
        a=[]
        for _ in range(r.randint(0,3)): a+=r.choice([['-i'],['-'],['-u','A'],['-uB'],['--unset=HOME'],['-0'],['-u','NO'],['-C','/tmp'],['--chdir=/nowhere'],['-u','']] if r.random()<.6 else [[]])
        if r.random()<.3:
            t=''.join(r.choice(['a','b ','"','\'','\\n','\\_','\\c','${A}','${NO}','$A',' ','X=1 ','\t','#','printf ','%s\\n ','\\"','\\\\','sh -c ','-i ','echo ']) for _ in range(r.randint(1,9)))
            a+=r.choice([['-S',t],['-S'+t],['-iS'+t],['--split-string='+t],['--split-string',t]])
        for _ in range(r.randint(0,2)): a+=[r.choice(['A=2','C=3','B=','C=x=y','=v','PATH=/nowhere'])]
        a+=r.choice([[],[],['printf','[%s]','a','b c'],['sh','-c','echo "$A-$B-$C"; pwd; exit 3'],['nosuchcommand'],['/etc/passwd'],['env'],['--','echo','x'],['sh','-c','kill -9 $$']])
        res=[]
        for exe in ('/usr/bin/env','/tmp/ub/env'):
            x=run(exe,a,'/tmp',env=env); res.append((137 if x[0]==-9 else x[0],sorted(x[1].split(b'\n')),bool(x[2]),x[2]))
    if res[0][:-1]!=res[1][:-1]:
        bad+=1
        if bad<=show: print('---',i,a,env); print(' GNU ',res[0]); print(' ours',res[1])
print(which,N,'cases',bad,'differ')
