# r.sh SEED COUNT [LINES]: random page, what differs with the text and rules
cd /tmp/w/ft; python3 gen.py $1 $2 > g$1.html; bash pg.sh g$1.html 0
python3 - $1 ${3:-12} <<'P'
import sys,re
n=sys.argv[1]; h=open(f'/tmp/w/ft/g{n}.html').read()
a=open(f'/tmp/w/ft/g{n}.a').read().split('\n'); b=open(f'/tmp/w/ft/g{n}.b').read().split('\n')
sp=re.findall(r"<div><span style='(.*?)'>(.*?)</span>",h)
import base64
rules=re.findall(r'@font-face\{.*?\}',h)
F={}
import glob
for p in glob.glob('/tmp/w/ft/f/*.ttf'): F[base64.b64encode(open(p,'rb').read()).decode()]=p.split('/')[-1][:-4]
def sh(r): return re.sub(r'data:font/ttf;base64,([A-Za-z0-9+/=]*)',lambda m:F.get(m[1],'?'),r)
k=0
for x,y in zip(a,b):
    if x!=y:
        i=int(x.split()[0]); X=x.split(); Y=y.split()
        if X[2:]==Y[2:] and abs(int(X[1])-int(Y[1]))<=len(sp[i][1])*0.5: continue
        k+=1
        if k>int(sys.argv[2]): continue
        i=int(x.split()[0]); t=i//4
        print(x,'|',y,'|',sp[i])
        for f in set(re.findall(r'F\d+',sp[i][0])): 
            for r in rules:
                if re.search(r"font-family:'?%s'?[;}]"%f,r,re.I): print('     ',sh(r))
print(k,'real')
P
