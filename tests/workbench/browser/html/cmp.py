# cmp.py LIST.json CHROME.json|- [SHOW]: ours beside Chromium (or beside what the file expects)
import json,sys,subprocess
L=json.load(open(sys.argv[1])); C=json.load(open(sys.argv[2])) if sys.argv[2]!='-' else [t['x'] for t in L]
show=int(sys.argv[3]) if len(sys.argv)>3 else 10
tag=sys.argv[4] if len(sys.argv)>4 else 'o'
with open('/tmp/w/h5/%s.in'%tag,'w') as f:
    for t in L:
        s=1 if (t['f'] not in ('','template') or t['s']==1) else 0
        f.write('%s\t%d\t%s\n'%(t['f'],s,t['d'].encode('utf-8','surrogatepass').hex()))
subprocess.run(['/tmp/w/h5/ours','/tmp/w/h5/%s.in'%tag,'/tmp/w/h5/%s.out'%tag],check=False)
O=open('/tmp/w/h5/%s.out'%tag,'rb').read().split(b'\x01')
bad=[]
for i,t in enumerate(L):
    o=O[i].decode('utf-8','replace') if i<len(O) else 'NONE'
    if t['s']==1 and not t['f']: C[i]=t['x']
    if o!=C[i]: bad.append((len(t['d']),i,o))
print(len(L),'cases,',len(bad),'differ')
bad.sort()
import difflib
for n,i,o in bad[:show]:
    t=L[i]; print('=====',t['n'],'context:',t['f'] or '-','|',repr(t['d'][:400]))
    d=[x for x in difflib.unified_diff(C[i].split('\n'),o.split('\n'),lineterm='',n=2)][2:]
    print('\n'.join(d[:16]))
