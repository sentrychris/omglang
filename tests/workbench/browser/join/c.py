# c.py FILE [FROM TO]: show conflict hunks number FROM..TO with line numbers
import sys
f=sys.argv[1]; a=int(sys.argv[2]) if len(sys.argv)>2 else 1; b=int(sys.argv[3]) if len(sys.argv)>3 else 999
L=open(f,encoding='utf-8',errors='surrogateescape').read().split('\n')
n=0;on=False
for i,l in enumerate(L):
    if l.startswith('<<<<<<< '): n+=1; on=True; print(f'--- #{n} line {i+1}', '' if not(a<=n<=b) else '') if a<=n<=b else None
    if on and a<=n<=b: print(l)
    if l.startswith('>>>>>>> '): on=False
