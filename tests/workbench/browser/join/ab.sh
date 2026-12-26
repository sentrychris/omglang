# ab.sh URL [LINES]: console of a page in mine (before the join) and in the joined browser
for b in mine browser; do timeout 40 /tmp/w/jb/$b --profile /tmp/w/jb/prof --console --dump --wait 3000 "$1" 2>&1 | tr -d '\r' | sed '/^<!DOCTYPE/,$d;/^<html/,$d' > /tmp/w/jb/ab.$b & done; wait
diff /tmp/w/jb/ab.mine /tmp/w/jb/ab.browser > /tmp/w/jb/ab.diff; wc -l < /tmp/w/jb/ab.diff; head -${2:-20} /tmp/w/jb/ab.diff | cut -c1-220
