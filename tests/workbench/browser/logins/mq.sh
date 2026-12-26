cd /tmp/w/inn; sed -i "s/inverted-colors': \['none', 'inverted'\],/color-foo': ['none'],/; s/'calc(100px + 20em)', 'calc(1000px \* 2)', //; s/, '2px'\]);$/]);/" mq.html
bash two.sh mq 1500 1500 0
/tmp/w/svg/browser --size 1292x762 --console --dump --wait 100 mq.html 2>&1 | sed '/^<!DOCTYPE/,$d' > mq.b
python3 - <<'P'
a=open('/tmp/w/inn/mq.a').read().split('\n'); b=open('/tmp/w/inn/mq.b').read().split('\n')
import re
n=0;k=0
for x,y in zip(a,b):
    if x!=y:
        mx=re.match(r'(\d+) (".*") (true|false) (.*)$',x); my=re.match(r'(\d+) (".*") (true|false) (.*)$',y)
        if mx.group(3)!=my.group(3):
            n+=1
            if n<14: print(x,'|',my.group(3),my.group(4))
        else:
            k+=1
            if k<14: print('  T',mx.group(2),'\n   ',mx.group(4),'\n   ',my.group(4))
print(n,k,len(a),len(b))
P
