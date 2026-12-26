# one.sh SEED 'BODY' [W H ZOOM]: a page of rollpic.js in both, side by side
cat > /tmp/w/geo/one.html <<P
<!DOCTYPE html><style>*{scrollbar-width:none}body{margin:8px;font-size:0;line-height:0}b{display:inline-block;width:13px;height:11px;background:#226}</style><body>$2<script>
let S = $1; const rnd = n => { S = (Math.imul(S, 1664525) + 1013904223) >>> 0; return Math.floor(S / 4294967296 * n) };
for (const e of document.querySelectorAll('div')) if (rnd(3) == 0) { e.scrollTop = [10, 25, 1000, 3][rnd(4)]; e.scrollLeft = [0, 12, 500, 7][rnd(4)] }
</script>
P
bash /tmp/w/geo/pic.sh /tmp/w/geo/one.html ${3:-500} ${4:-358} ${5:-1}
