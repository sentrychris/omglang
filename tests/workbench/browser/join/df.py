# df.py K [LINES] [ONLY]: failing tests of q-K, a line diff of expected and got; never more than 6000 characters
import sys,re,difflib
k=sys.argv[1]; n=int(sys.argv[2]) if len(sys.argv)>2 else 8; only=sys.argv[3] if len(sys.argv)>3 else ''
T=open(f'/tmp/w/jt/{k}.txt',errors='replace').read()
parts=re.split(r"\n(?=  [✓✗] |== |ended)",'\n'+T); out=''
def un(s):
    s=s.strip()
    if s.startswith("$'"):
        s=s[2:-1] if s.endswith("'") else s[2:]
        return s.replace("\\'","'").replace('\\\\','\\')
    return re.sub(r'\\(.)',r'\1',s)
for p in parts:
    p=p.lstrip('\n')
    if not p.startswith('  ✗') or only not in p.split('\n')[0]: continue
    m=re.match(r"  ✗ (.*)\n      expected: (.*?)\n      got:      (.*)",p,re.S)
    if not m: out+=p[:300]+'\n'; continue
    a,b=un(m[2]).split('\n'),un(m[3]).split('\n')
    out+=f'✗ {m[1]} {len(a)} {len(b)}\n'; c=0
    for l in difflib.unified_diff(a,b,lineterm='',n=0):
        if l.startswith(('---','+++','@@')): continue
        out+='   '+l[:190]+'\n'; c+=1
        if c>=n: break
print(out[:6000])
