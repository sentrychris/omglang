# look.sh SEED HOWMANY: the random pictures on which the browsers differ
export OUT=/tmp/w/pics/s$1 PORT=$((18600+2*$1)); O=$OUT; bash /tmp/w/pics/two.sh "choose-images.html?$1#show" 0
for f in a b; do grep '^[0-9]*: ' $O/$f.txt > $O/${f}1; done; diff $O/a1 $O/b1 | grep -c "^<"
for n in $(diff $O/a1 $O/b1 | grep "^<" | head -$2 | sed 's/^< \([0-9]*\):.*/\1/'); do grep -h "^$n:" $O/a1 $O/b1; python3 - $n $O <<'E2'
import sys,re
t=open(sys.argv[2]+'/a.txt').read()
m=re.search(r'(?ms)^'+sys.argv[1]+r' <.*?(?=^\d+ <|^\d+: )',t); print(re.sub(r'\s+',' ',m.group(0))[:700])
E2
done
