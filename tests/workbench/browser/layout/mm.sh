# mm.sh NAME: the page pages/js/NAME.html in Chromium and here
cd /tmp/w/psl; f=tests/browser/pages/js/$1.html
NODE_PATH=$(npm root -g) node /tmp/w/geo/log.js $PWD/$f > /tmp/w/geo/m1 &
bash /tmp/w/svg/page/b.sh 2>&1 | head -20 && /tmp/w/svg/browser --console --dump $f 2>&1 | sed '/^<html>/,$d' > /tmp/w/geo/m2; wait; diff /tmp/w/geo/m1 /tmp/w/geo/m2 | head -${2:-30}; wc -l < /tmp/w/geo/m1
