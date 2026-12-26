# all.sh PAGE...: build, then what differs from Chromium (its empty messages of DOMExceptions left out)
out=$(bash /tmp/w/svg/page/b.sh 2>&1 | tail -4)
case "$out" in *built:*) ;; *) echo "$out"; exit 1;; esac
for p in "$@"; do echo "== $p"; bash /tmp/w/ce/pg.sh $p.html 40 ${W:-500} > /dev/null
sed -E 's/Uncaught ([A-Z][A-Za-z]*: )?The result[^|]*/Uncaught ... /g; s/Uncaught (NotSupportedError|SyntaxError|HierarchyRequestError|InvalidStateError)?:? ?[^|]*NotSupportedError Failed/Uncaught ... Failed/g; s/Uncaught  NotSupportedError The result[^|]*/Uncaught ... /g' /tmp/w/ce/pg.a > /tmp/w/ce/x.a
sed -E 's/Uncaught ([A-Z][A-Za-z]*: )?The result[^|]*/Uncaught ... /g; s/Uncaught (NotSupportedError|SyntaxError|HierarchyRequestError|InvalidStateError)?:? ?[^|]*NotSupportedError Failed/Uncaught ... Failed/g; s/Uncaught  NotSupportedError The result[^|]*/Uncaught ... /g' /tmp/w/ce/pg.b > /tmp/w/ce/x.b
diff -a /tmp/w/ce/x.a /tmp/w/ce/x.b | cut -c1-${W:-500} | head -${L:-30}; done
