# ed.py FILE: replaces from stdin blocks  <<<<\nold\n====\nnew\n>>>>
import sys
p=sys.argv[1]; s=open(p).read(); t=sys.stdin.read()
n=0
for b in t.split('<<<<\n')[1:]:
    b=b[:b.index('\n>>>>')+1] if '\n>>>>' in b else b
    old,new=b.split('====\n',1)
    c=s.count(old)
    if c!=1: print('NOT ONCE (%d): %r'%(c,old[:120])); sys.exit(1)
    s=s.replace(old,new); n+=1
open(p,'w').write(s); print(n,'edits')
