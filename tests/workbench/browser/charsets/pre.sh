cd /tmp/w/enc; NODE_PATH=$(npm root -g) node pre.js $1 $2; ./run pre pre.in > pre.got; paste pre.want pre.got pre.in | python3 -c "
import sys,re
n=0
for l in sys.stdin:
    a,b,c=l.rstrip('\n').split('\t')
    t=bytes.fromhex(c).decode()
    if a!=b and not re.search(r'<meta[^>]*charset[^>]*charset *=',t,re.I):
        n+=1
        if n<16: print(a,'| ours',b,'|',re.sub('  +','_',t)[:330])
print(n)"
