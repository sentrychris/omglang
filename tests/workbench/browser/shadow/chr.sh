# the pages of names.txt in Chromium against want/, noise taken out
cd /tmp/w/idl
one() { NODE_PATH=$(npm root -g) node tool/con.js "/tmp/w/psl/tests/browser/pages/js/$1.html" 6000 2>&1 | grep -av '^This element does not support attachShadow$\|^Found declarative shadowrootmode\|^A second declarative\|^Invalid declarative\|HTML R null cur\|^Uncaught.*favicon' > /tmp/w/shd/mk/$1.chr; grep -av 'HTML R null cur' /tmp/w/psl/tests/browser/want/js-$1.txt | diff -a /tmp/w/shd/mk/$1.chr - > /tmp/w/shd/mk/$1.dif && echo "same $1" || { echo "== $1"; head -6 /tmp/w/shd/mk/$1.dif | cut -c1-200; }; }
export -f one; xargs -P 3 -I{} bash -c 'one {}' < ${1:-/tmp/w/shd/mk/names.txt}
