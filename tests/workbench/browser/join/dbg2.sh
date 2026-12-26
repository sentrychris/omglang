# dbg2.sh 'python that edits s (browser.omg)': builds /tmp/w/jb/dbg
d=/tmp/w/jdbg; rm -rf $d; mkdir -p $d; cd /tmp/w/stack; tar --exclude=.git --exclude=vscode --exclude=docs --exclude=tests -cf - . | tar -C $d -xf -; cd $d
python3 -c "
p='tools/browser/browser.omg'; s=open(p).read()
$1
open(p,'w').write(s)"
timeout 70 bin/omg --build tools/browser/browser.omg /tmp/w/jb/dbg | grep -v ^built
