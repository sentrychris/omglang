# dd.sh FILE...: each script in node and in the engine /tmp/w/je/en, differences
for f in "$@"; do node $f > /tmp/w/je/a.txt 2>&1; timeout 60 ${EN:-/tmp/w/je/en} $f > /tmp/w/je/b.txt 2>&1; echo "== $f"; diff /tmp/w/je/a.txt /tmp/w/je/b.txt; done
