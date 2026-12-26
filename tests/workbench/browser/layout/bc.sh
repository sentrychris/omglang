cd /tmp/w/psl && for f in tools/browser/counters.omg tests/browser/check.omg; do bin/omg --check $f || exit 1; done
bin/omg --build tests/browser/check.omg /tmp/w/geo/check | grep -v "^built"; true
