# nojs.sh SEED: a random page without its scripts, with the engine on and off: the same picture?
cd /tmp/w/shd/r; mkdir -p n; node gen.js $1 | perl -0pe 's/<script\b.*?<\/script>//gs' > n/$1.html
grep -q '<head>' n/$1.html && perl -0pe 's/<head>/<head><script>1<\/script>/' n/$1.html > n/$1j.html || { echo "<script>1</script>" | cat - n/$1.html > n/$1j.html; }
perl -0pi -e 's/\A<script>1<\/script>\n(<!DOCTYPE[^>]*>)/$1<script>1<\/script>/i' n/$1j.html
for k in "" j; do timeout 30 /tmp/w/svg/browser --page-only --size 800x1500 --screenshot n/$1$k.png n/$1$k.html > n/$1$k.log 2>&1; done
cmp -s n/$1.png n/$1j.png && echo "$1 same $(stat -c %s n/$1.png) $(grep -c shadowrootmode n/$1.html)" || echo "$1 DIFFERENT $(grep -c shadowrootmode n/$1.html)"
