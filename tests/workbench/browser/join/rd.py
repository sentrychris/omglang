import re,difflib,sys
s=open(__import__('sys').argv[1]).read()
for m in re.finditer(r'✗ (.*)',s):
    i=m.start(); e=s.index('expected:',i); g=s.index('got:',e); n=s.find('\n  ✓',g); k=s.find('\n  ✗',g)
    n=min([x for x in (n,k,len(s)) if x>0])
    f=lambda t:[re.sub(r'^\d+ ','',x) for x in t.strip().strip("$'").split('\n')]
    print(m[1]); print('\n'.join(list(difflib.unified_diff(f(s[e+9:g]),f(s[g+4:n]),lineterm='',n=2))[2:])[:1500])
