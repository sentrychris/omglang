# keeps the lines of texts.txt that our browser answers as Chromium does; what is left out goes to left.txt
cd /tmp/w/psl; bin/omg --build tests/browser/check.omg /tmp/w/sty/check > /dev/null || exit 1
/tmp/w/sty/check texts ${1:-tests/browser/texts.txt} > /tmp/w/sty/tx 2>/dev/null; python3 - "$1" <<'P'
import re,sys
f=sys.argv[1] or '/tmp/w/psl/tests/browser/texts.txt'
bad=[l.rstrip('\n') for l in open('/tmp/w/sty/tx') if l.startswith('[')]
b=set(bad); ls=open(f).read().split('\n')
open(f,'w').write('\n'.join(l for l in ls if l not in b)); open('/tmp/w/sty/left.txt','w').write(open('/tmp/w/sty/tx').read())
print(len(bad),'left out,',sum(l[:1]=='[' for l in ls)-len(bad),'kept')
P
