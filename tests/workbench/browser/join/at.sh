# at.sh COMMIT: check of that commit's layout.omg with everything else of now -> /tmp/w/jb/check-old
d=/tmp/w/jold; rm -rf $d; mkdir -p $d; cd /tmp/w/stack; tar --exclude=.git --exclude=vscode --exclude=docs -cf - . | tar -C $d -xf -; git show $1:tools/browser/layout.omg > $d/tools/browser/layout.omg
sed -i 's/moved_by(box, /moved_by(box.st, /;s/moved_by(b, /moved_by(b.st, /' $d/tools/browser/flex.omg $d/tools/browser/tables.omg
cd $d; timeout 70 bin/omg --build tests/browser/check.omg /tmp/w/jb/check-old | grep -v ^built
