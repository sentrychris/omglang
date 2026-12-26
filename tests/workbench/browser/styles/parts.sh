# parts.sh A|B: a part of tests/browser.sh by itself, in a copy of the tree: A layout, painting and
# style sheets, B HTTP and JavaScript with all pages. Result in /tmp/w/geo/part-A.txt
p=$1; c=/tmp/w/copy-$p; rm -rf $c; mkdir -p $c; tar -C /tmp/w/psl --exclude=.git -cf - . | tar -C $c -xf -; cd $c; git init -q .
python3 - $p <<'P'
import sys,re
s=open('tests/browser.sh').read(); p=sys.argv[1]
head=s[:s.index('section "Browser: its parts')]
def between(a,b): return s[s.index(a):s.index(b)]
if p=='A':
    head=re.sub(r'^br_build (js|wycheproof|server|pour|addresses|letters) .*\n','',head,flags=re.M)
    body='br_built check\n'+between('assert_eq "sums and colours in style','# === Layout and painting').split('# PNG and GIF')[0]+between('# === Layout and painting','# === HTTP')
else:
    head=re.sub(r'^br_build wycheproof .*\n','',head,flags=re.M)
    body='br_built check\nbr_built browser\n'+between('# === HTTP','# === TLS')
open('tests/browser-part.sh','w').write(head+body+'\n'+(s[s.rindex('\nfi\n')+4:]))
P
bash tests/browser-part.sh > /tmp/w/geo/part-$p.txt 2>&1; echo "ended $?" >> /tmp/w/geo/part-$p.txt
