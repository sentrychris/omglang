cd /tmp/w/sty; /tmp/w/psl/bin/omg --build gt.omg gt > /dev/null || exit 1
./gt vlist.txt plist.txt > gt.out; python3 cmp.py "$@" | cut -c1-230
