#!/bin/bash
# cmpb.sh OLD NEW FILE: does this program become the same machine code with both toolchains?
n=$(echo $3 | tr / _); d=/tmp/w/cmpb
$1/omg --build $3 $d/$n.a >/dev/null 2>&1 || exit 0
$2/omg --build $3 $d/$n.b >/dev/null 2>&1
cmp -s $d/$n.a $d/$n.b && echo same || echo "differs $3"
