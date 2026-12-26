# shell.sh NAME...: only these scripts of tests/desktop-shell.sh; leaves what came out in /tmp/os/wifi/ui/out
cd /tmp/os/wf
python3 -I - "$@" <<'P'
import sys,re
s=open('tests/desktop-shell.sh').read(); n=sys.argv[1:]
s=re.sub(r'for name in launcher [^;]*;','for name in '+' '.join(n)+';',s)
s=s.replace('DS="$TMPDIR_TEST/desktop-shell"','DS=/tmp/os/wifi/ui/ds')
out=[]
for l in s.split('\n'):
    m=re.match(r'\s+ds_check (\w+)',l)
    if m and m.group(1) not in n+['parts']: continue
    out.append(l)
s='\n'.join(out)
open('tests/some_shell.sh','w').write(s)
P
for d in "$@"; do rm -rf /tmp/os/wifi/ui/ds/$d; done
tests/run.sh some_shell 2>&1 | grep "✗\|^  *[-+]\|passed\|failed" | head -${LINES:-60}
unlink tests/some_shell.sh
