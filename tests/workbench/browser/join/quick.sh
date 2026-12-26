# quick.sh: part B of tests/browser.sh (HTTP, scripts, pages, memory, files) in four pieces at the same
# time, each with ports of its own, in a copy of the tree. Results in /tmp/w/jt/q-1.txt ... q-4.txt
# quick.sh start; then quick.sh wait SECONDS, which says what is done and what failed
if [ "$1" = start ]; then
c=/tmp/w/jcopy-q; rm -rf $c /tmp/w/jt/q-*.txt; mkdir -p $c/.bins; tar -C /tmp/w/stack --exclude=.git -cf - . | tar -C $c -xf -; cd $c; git init -q .
( bin/omg --build tools/browser/browser.omg .bins/browser & bin/omg --build tests/browser/check.omg .bins/check & bin/omg --build tools/browser/js/run.omg .bins/js & bin/omg --build tests/browser/server.omg .bins/server & bin/omg --build tests/browser/pour.omg .bins/pour & wait ) >/dev/null 2>&1
python3 - <<'P'
import re
s=open('tests/browser.sh').read()
head=s[:s.index('section "Browser: its parts')]
head=re.sub(r'^br_build \w+ .*\n','',head,flags=re.M)
head=head.replace('    "$OMG_NATIVE" --build "$2" "$BR_W/$1" >/dev/null 2>&1 &\n','    cp ".bins/$1" "$BR_W/$1" &\n')+'\n'.join('br_build %s x; br_built %s'%(n,n) for n in 'browser check js server pour'.split())+'\nbr_built() { :; }\n'
J=s.index('# === JavaScript')
def between(a,b,f=0): i=s.index(a,f); return s[i:s.index(b,i)]
http=between('# === HTTP','assert_contains "a page is fetched"')
fetch=between('assert_contains "a page is fetched"','# === JavaScript')
js=between('# === JavaScript','br_page() {')
page=between('br_page() {','if [ "$(br fonts)" = "found" ]; then',J)
body=between('if [ "$(br fonts)" = "found" ]; then','    section "Browser: what it remembers"',J).split('\n')[1:]
rest=between('    section "Browser: what it remembers"','else\n    echo "  (no TrueType')
end=between('curl -s -m 5 "$BR_AT/quit"','# === TLS')
tail=s[s.rindex('\nfi\n')+4:]
defs=[]; rest_=[]; ins=False
for l in body:
    if re.match(r'    br_\w+\(\) \{',l) and 'br_endless' not in l: ins=not l.rstrip().endswith('}'); defs.append(l); continue
    if ins:
        defs.append(l)
        if l.startswith('    }'): ins=False
        continue
    rest_.append(l)
body=rest_
stm=[]; pre=[]; cur=None
for l in body:
    if l.startswith('    assert_'):
        if cur: stm.append(cur)
        cur=pre+[l]; pre=[]
    elif cur is not None and re.match(r'    (#|printf|br_endless\(\))',l) :
        stm.append(cur); cur=None; pre=[l]
    elif cur is None: pre.append(l)
    else: cur.append(l)
if cur: stm.append(cur)
stm=['\n'.join(x) for x in stm]
srv=[x for x in stm if 'BR_PORT' in x or 'BR_AT' in x]; own=[x for x in stm if x not in srv]
print(len(stm),'pages:',len(own),'without server')
page+='\n'.join(defs)+'\n'
parts=[fetch+js+page+'\n'.join(srv), page+'\n'.join(own[0::2]), page+'\n'.join(own[1::2]), page+rest]
for i,b in enumerate(parts,1):
    t=head.replace('BR_PORT=19971','BR_PORT=19%d71'%(4+i)).replace('BR_TLS_PORT=19972','BR_TLS_PORT=19%d72'%(4+i))+http+b+'\n'+end+tail
    open('tests/browser-q%d.sh'%i,'w').write(t)
P
for i in 1 2 3 4; do ( bash tests/browser-q$i.sh > /tmp/w/jt/q-$i.txt 2>&1; echo "ended $?" >> /tmp/w/jt/q-$i.txt ) > /dev/null 2>&1 & done
exit 0
fi
s=$(date +%s); while [ $(($(date +%s) - s)) -lt ${2:-40} ]; do [ $(cat /tmp/w/jt/q-*.txt | grep -c '^ended') = 4 ] && break; sleep 1; done
for i in 1 2 3 4; do echo "$i: $(grep -c ✓ /tmp/w/jt/q-$i.txt) right, $(tail -1 /tmp/w/jt/q-$i.txt | cut -c1-90)"; done; grep -h -A${3:-6} ✗ /tmp/w/jt/q-*.txt | cut -c1-200
