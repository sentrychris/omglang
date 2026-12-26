# lr.py: pieces from stdin (html TAB css TAB width): height and where the elements are, in both
import sys; sys.argv=['x','1','0']; src=open('/tmp/w/brk/red.py').read().split("sys.path.insert(0,'/tmp/w/brk')\no=")[0]; exec(src)
qs=[(l.rstrip('\n').split('\t')+['','',''])[:3] for l in sys.stdin if l.strip()]
qs=[[h,c,'',w or '0px'] for h,c,w in qs]
for q,(a,b) in zip(qs,ask(qs)): print('same' if a==b else 'DIFF',q[0],q[1],q[3],'\n      C',a,*([] if a==b else ['\n      O',b]))
