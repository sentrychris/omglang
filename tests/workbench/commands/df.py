import subprocess,sys,random,re
r=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); show=int(sys.argv[3])
env={'PATH':'/usr/bin:/bin','LC_ALL':'C.UTF-8','TZ':'UTC'}
def run(e,a): 
    p=subprocess.run([e]+a,capture_output=True,env=env,timeout=20); return p.returncode,p.stdout,p.stderr
F=['source','fstype','itotal','iused','iavail','ipcent','size','used','avail','pcent','file','target']
bad=0
for i in range(N):
    a=[]
    for _ in range(r.randint(0,3)):
        a+=r.choice([['-a'],['-h'],['-H'],['-i'],['-k'],['-l'],['-P'],['-T'],['-BM'],['-BMB'],['-BKiB'],['-B1000'],['-B',str(r.randint(1,5000000))],['--total'],['--output'],['--output='+','.join(r.sample(F,r.randint(1,5)))],['-t',r.choice(['ext4','tmpfs','proc','foo'])],['-x',r.choice(['ext4','tmpfs','proc'])],['--si'],['--sync'],['--output=foo']])
    for _ in range(r.choice([0,0,1,2,3])): a.append(r.choice(['/','/dev','/dev/null','/proc','/proc/self','/etc/passwd','/tmp','/dev/shm','/dev/vda','/dev/vdc','/opt/rclone','/opt/claude-code','nofile','','/sys/fs/cgroup/cpu','/opt','/bin','.','/dev/pts','/mnt/attach/project-files']))
    g=run('/usr/bin/df',a); o=run('/tmp/ub/df',a)
    def f(x):
        t=re.sub(rb'(?<!\d)\d{4,}(?!-)',lambda m:b'N',x[1]) if 0 else x[1]
        return x[0],t,bool(x[2])
    if f(g)!=f(o):
        g=run('/usr/bin/df',a)
        if f(g)==f(o): continue
        bad+=1
        if bad<=show: print('---',a); print(g[1].decode(),g[0],g[2]); print(o[1].decode(),o[0],o[2])
print('df',N,bad)
