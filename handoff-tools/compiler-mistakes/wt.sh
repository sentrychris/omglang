#!/bin/bash
# wt.sh: build src/ std/ tests/ of the repository in /tmp/bd (a clone); /tmp/tc3 and /tmp/checked3 (checked memory)
# become links to new directories, so that what is running with an older build goes on undisturbed.
set -e
[ -d /tmp/bd ] || git clone -q /home/user/omglang /tmp/bd
cd /tmp/bd; rm -rf src std tests; cp -r /home/user/omglang/src /home/user/omglang/std /home/user/omglang/tests .
scripts/build.sh >/dev/null; N=/tmp/builds/$(date +%s); mkdir -p $N; cp -r bin $N/tc; cp -r bin $N/checked
bash /home/user/omglang/tests/memory/apply.sh $N/checked/x64 >/dev/null
[ -L /tmp/tc3 ] || rm -rf /tmp/tc3; [ -L /tmp/checked3 ] || rm -rf /tmp/checked3
ln -sfn $N/tc /tmp/tc3; ln -sfn $N/checked /tmp/checked3
