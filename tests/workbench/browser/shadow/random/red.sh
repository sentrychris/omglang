# red.sh SEED...: each cut down, three at a time
cd /tmp/w/shd/r; export NODE_PATH=$(npm root -g)
for i in "$@"; do echo $i; done | xargs -P 3 -I{} sh -c 'node reduce.js o/{}.html $STEPS > o/{}.red 2>&1'
for i in "$@"; do echo "=== $i"; cut -c1-420 o/$i.red | head -${L:-14}; done
