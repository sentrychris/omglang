# auto.py FILE: resolves hunks whose changes do not touch each other word by word; writes a log
import sys,re,subprocess,os,tempfile
f=sys.argv[1]; T=open(f,encoding='utf-8',errors='surrogateescape').read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
tok=re.compile(r'\n|[ \t]+|\w+|[^\w\s]')
n=[0,0]; log=open('/tmp/w/j3/auto.log','a')
def esc(s): return ''.join(t.replace('\n','\\n')+'\n' for t in tok.findall(s))
def one(m):
    a,b,c=m.groups(); n[0]+=1
    if b.strip()=='' : return m.group(0)
    d=tempfile.mkdtemp()
    for k,v in zip('abc',(a,b,c)): open(f'{d}/{k}','w',encoding='utf-8',errors='surrogateescape').write(esc(v))
    r=subprocess.run(['git','merge-file','-p',f'{d}/a',f'{d}/b',f'{d}/c'],capture_output=True)
    if r.returncode!=0: return m.group(0)
    s=''.join(l.replace('\\n','\n') for l in r.stdout.decode('utf-8','surrogateescape').split('\n'))
    n[1]+=1; log.write(f'=== {f} hunk {n[0]}\n{s}'); return s
R=pat.sub(one,T); open(f,'w',encoding='utf-8',errors='surrogateescape').write(R); print(f,n)
