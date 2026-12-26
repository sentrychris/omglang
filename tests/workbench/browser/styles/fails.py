import re,sys,difflib
L=open(sys.argv[2] if len(sys.argv)>2 else '/tmp/w/geo/suite.txt',errors='replace').read().split('\n')
i=0
while i<len(L):
    if L[i].startswith('  ✗ '):
        name=L[i]; j=i+1; exp=[];got=[];cur=None
        while j<len(L) and not re.match(r'  [✓✗] |== ',L[j]):
            if L[j].startswith('      expected: '): cur=exp; cur.append(L[j][16:])
            elif L[j].startswith('      got:      '): cur=got; cur.append(L[j][16:])
            elif cur is not None: cur.append(L[j])
            j+=1
        print(name)
        d=[x for x in difflib.unified_diff(exp,got,lineterm='',n=0) if not x.startswith(('---','+++','@@'))]
        for x in d[:int(sys.argv[1]) if len(sys.argv)>1 else 14]: print('   ',x[:260])
        i=j
    else: i+=1
