# v.py FILE FROM TO: hunks as changes from the base
import sys,re,difflib
f=sys.argv[1]; a=int(sys.argv[2]); b=int(sys.argv[3]); W=int(sys.argv[4]) if len(sys.argv)>4 else 170; H=int(sys.argv[5]) if len(sys.argv)>5 else 40
T=open(f,encoding='utf-8',errors='surrogateescape').read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
def d(x,y):
    out=[l for l in difflib.unified_diff(x.split('\n'),y.split('\n'),n=0,lineterm='')][2:]
    out=[('~' if l.startswith('@@') else l[:W]) for l in out]
    return out if len(out)<=H else out[:H]+[f'... {len(out)-H} more']
for i,m in enumerate(pat.finditer(T),1):
    if a<=i<=b:
        A,B,C=m.groups(); print(f'##{i} line {T.count(chr(10),0,m.start())+1}')
        if B.strip()=='': print('MINE+'); print('\n'.join(l[:W] for l in A.rstrip().split('\n')[:H])); print('THEIRS+'); print('\n'.join(l[:W] for l in C.rstrip().split('\n')[:H]))
        else: print('MINE'); print('\n'.join(d(B,A))); print('THEIRS'); print('\n'.join(d(B,C)))
