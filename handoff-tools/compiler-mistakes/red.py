#!/usr/bin/env python3
# red.py FILE WAY: fewer lines, the same difference from the VM
import subprocess,sys,os,re
f=sys.argv[1]; way=sys.argv[2]; TC=os.environ.get('TC','/tmp/tc1'); d=f'/tmp/w/red{os.getpid()}'; os.makedirs(d,exist_ok=True)
def run(c):
    try: p=subprocess.run(c,capture_output=True,timeout=10,stdin=subprocess.DEVNULL)
    except subprocess.TimeoutExpired: return 'timeout'
    return p.returncode,p.stdout,p.stderr.decode('utf8','replace').strip().split('\n')[-1].split(':')[0]
def bad(ls):
    p=d+'/p.omg'; open(p,'w',errors='surrogateescape').write('\n'.join(ls)+'\n')
    c=run([TC+'/omg','--compile',p,d+'/p.omgb'])
    if c=='timeout' or c[0]!=0: return False
    a=run([TC+'/omg','--vm',p])
    if a=='timeout': return False
    if way=='x64': b=run([TC+'/omg',p])
    elif way=='js':
        run([TC+'/omg','--emit-js',p,d+'/p.js']); b=run(['node',d+'/p.js'])
    elif way=='mem': run(['/tmp/checked1/omg','--build',p,d+'/m']); b=run([d+'/m'])
    elif way=='arm': run([TC+'/omg','--build',p,d+'/a','--target','linux-arm64']); b=run(['qemu-aarch64','-s','70000000','-L','/usr/aarch64-linux-gnu',d+'/a'])
    else:
        run([TC+'/omg','--emit-c',p,d+'/c.c'])
        cc=['gcc','-O1'] if way=='c' else ['clang','-O2']
        run(cc+['-w','-I',TC,d+'/c.c','-o',d+'/c','-lm','-ldl']); b=run([d+'/c'])
    return b!='timeout' and a!=b
ls=open(f,errors='surrogateescape').read().split('\n')
assert bad(ls),'no difference'
n=len(ls)//2
while n>=1:
    i=0
    while i<len(ls):
        t=ls[:i]+ls[i+n:]
        if t and bad(t): ls=t
        else: i+=n
    n//=2
# cut whole blocks { ... }
ch=True
while ch:
    ch=False
    for i in range(len(ls)):
        if ls[i].count('{')>ls[i].count('}'):
            k=i; b=0
            while k<len(ls):
                b+=ls[k].count('{')-ls[k].count('}'); k+=1
                if b<=0: break
            for t in (ls[:i]+ls[k:], ls[:i]+ls[i+1:k-1]+ls[k:]):
                if t and bad(t): ls=t; ch=True; break
            if ch: break
        elif bad(ls[:i]+ls[i+1:]): ls=ls[:i]+ls[i+1:]; ch=True; break
print('\n'.join(ls))
