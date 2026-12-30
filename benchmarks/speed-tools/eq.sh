#!/bin/bash
# eq.sh A B TREE: do both toolchains (their bin/omg) make the same machine code of every program of the corpus? Prints those that differ, with both sizes
A=$1; B=$2; T=$3; export A B; cd $T; rm -rf /tmp/w/eq; mkdir -p /tmp/w/eq
one() { n=$(basename $1 .omg); $A --build $1 /tmp/w/eq/$n.a >/dev/null 2>&1; $B --build $1 /tmp/w/eq/$n.b >/dev/null 2>&1; [ -f /tmp/w/eq/$n.a ] || { rm -f /tmp/w/eq/$n.b; exit 0; }; cmp -s /tmp/w/eq/$n.a /tmp/w/eq/$n.b || echo "$n $(stat -c %s /tmp/w/eq/$n.a /tmp/w/eq/$n.b | tr '\n' ' ')"; rm -f /tmp/w/eq/$n.?; }
export -f one; ls tests/conformance/*.omg tests/work/*.omg benchmarks/runtime/*.omg ${4:-} 2>/dev/null | xargs -P 3 -I{} bash -c 'one {}'; echo compared
