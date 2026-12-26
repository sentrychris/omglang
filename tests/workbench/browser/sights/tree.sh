# tree.sh SEED STEP: every element and where it is, what differs
cd /tmp/w/see; timeout 25 bash dbg.sh $1 $2 'nodes.map(n => " @@" + n.id + " in " + (n.parentNode ? n.parentNode.id || "body" : "none") + " " + n.style.cssText + " @" + line(n.getBoundingClientRect())).join("")' > t.txt
grep "^C DBG" t.txt | sed 's/^C DBG//;s/ @@/\n/g' > t.c; grep "^DBG" t.txt | sed 's/^DBG//;s/ @@/\n/g' > t.o; diff t.c t.o
