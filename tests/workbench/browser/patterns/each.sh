# each.sh FILE.html: every T(...) line of it as a page of its own, four at once
cd /tmp/w/rx; rm -rf each; mkdir each; grep "^T('" $1 | while IFS= read -r l; do n=$(echo "$l" | sed "s/^T('\([^']*\)'.*/\1/"); { echo '<!doctype html><meta charset=utf-8><script>'; grep "^const T" $1; echo "$l"; echo '</script>'; } > each/$n.html; done
one() { timeout ${LIM:-25} /tmp/w/svg/browser --console --dump --wait 20000 each/$1.html 2>&1 | sed '/^<!DOCTYPE/I,$d;/^<html>/,$d' | cut -c1-200 > each/$1.txt; [ -s each/$1.txt ] || echo "$1 NOTHING" > each/$1.txt; }
export -f one; ls each | grep html | sed 's/.html//' | xargs -P 4 -I{} bash -c 'one {}'; cat each/*.txt
