#!/bin/sh
/tmp/av1/build.sh; cd /tmp/w/av1; bin/omg --check tools/video/av1.omg 2>&1 | head -${L:-30} | cut -c1-200; bin/omg --build /tmp/av1/dump.omg /tmp/av1/dump >/dev/null && for f in "$@"; do echo "== $f"; /tmp/av1/films/cmp.sh /tmp/av1/films/$f; done
