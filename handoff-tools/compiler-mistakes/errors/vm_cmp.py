# the VM inside an omg built through C, before and after, in turns
import subprocess,resource,os,time
def run(c):
    p=subprocess.Popen(c,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); _,st,ru=os.wait4(p.pid,0); return ru.ru_utime,ru.ru_maxrss,st
jobs={'compile src/compiler.omg':['--compile','/tmp/w3/src/compiler.omg','/tmp/w/lk/x.omgb'],
      'emit C of itself':['--emit-c','/tmp/w3/src/compiler.omg','/tmp/w/lk/x.c'],
      'vm calls':['--vm','/tmp/w/lk/sp/src/calls.omg','22'],
      'vm errors 100k':['--vm','v.omg','30000']}
for n,a in jobs.items():
    t={4:[],5:[]}; m={}
    for _ in range(12):
        for v in (4,5):
            u,r,st=run([f'./omg{v}c']+a); t[v].append(u); m[v]=(r//1024,st)
    print(f'{n:26} {min(t[4]):.3f} {min(t[5]):.3f} {100*min(t[5])/min(t[4])-100:+.0f}%  MB {m[4]} {m[5]}',flush=True)
