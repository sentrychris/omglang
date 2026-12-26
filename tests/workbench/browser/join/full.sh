c=/tmp/w/jcopy-f; rm -rf $c; mkdir -p $c; cd /tmp/w/stack; tar --exclude=.git -cf - . | tar -C $c -xf -; cd $c; git init -q .
timeout 900 bash tests/browser.sh > /tmp/w/jt/full.txt 2>&1; echo "ended $? $SECONDS" >> /tmp/w/jt/full.txt
