import subprocess,sys
def syms(p):
    o=subprocess.run(['nm','-n',p],capture_output=True,text=True).stdout.split('\n')
    r=[(int(l.split()[0],16),l.split()[2]) for l in o if len(l.split())==3]
    return {n:b-a for (a,n),(b,_) in zip(r,r[1:])}
a=syms(sys.argv[1]); b=syms(sys.argv[2])
for n in b:
    if a.get(n)!=b[n]: print(n,a.get(n),b[n])
for n in a:
    if n not in b: print('gone',n)
