# dbg.sh: a browser that says what error stopped a layout -> /tmp/w/jb/dbg
d=/tmp/w/jdbg; rm -rf $d; mkdir -p $d; cd /tmp/w/stack; tar --exclude=.git --exclude=vscode --exclude=docs --exclude=tests -cf - . | tar -C $d -xf -; cd $d
python3 - <<'P'
import re
p='tools/browser/browser.omg'; s=open(p).read()
s=re.sub(r'(proc trip\(e\) \{\n)',r'\1    emit "TRIPPED " + e\n',s,1); open(p,'w').write(s)

timeout 70 bin/omg --build tools/browser/browser.omg /tmp/w/jb/dbg | tail -1
