# copies the tree and runs suites there: suite.sh NAME...   result in /tmp/w/geo/suite.txt
rm -rf /tmp/w/copy; mkdir -p /tmp/w/copy; tar -C /tmp/w/psl --exclude=.git -cf - . | tar -C /tmp/w/copy -xf -
cd /tmp/w/copy; [ -d .git ] || git init -q . 
tests/run.sh "$@" > /tmp/w/geo/suite.txt 2>&1; echo "ended $?" >> /tmp/w/geo/suite.txt
