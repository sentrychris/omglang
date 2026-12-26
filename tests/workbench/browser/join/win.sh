# win.sh NAME: runs tests/browser/NAME.script in a desktop of its own, as saving.sh does
cd /tmp/w/stack; W=/tmp/w/jb/win; mkdir -p $W; P=19781
[ -x $W/desk ] || bin/omg --build tools/desktop/server/server.omg $W/desk >/dev/null
[ -x $W/server ] || bin/omg --build tests/browser/server.omg $W/server >/dev/null
[ -x $W/pour ] || bin/omg --build tests/browser/pour.omg $W/pour >/dev/null
$W/server $P > $W/server.log 2>&1 & sp=$!
printf '#!/bin/bash\nexec %s "$@"\n' "/tmp/w/jb/browser --profile $W/prof --proxy http://localhost:$P" > $W/start; chmod +x $W/start
sleep 0.5; place=$W/user-$1; rm -rf $place $W/prof; mkdir -p $place/home $place/run
sed -e "s|START|$W/start|" -e "s|DOWN|$place/home/Downloads|g" -e "s|SITE|localhost:$P|g" -e "s|POUR||" ${2:-tests/browser/$1.script} > $place/script
env -u XDG_DATA_HOME HOME=$place/home XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere XDG_RUNTIME_DIR=$place/run OMG_FONTS=/tmp/w/stack/tools/draw/fonts timeout ${T:-40} $W/desk --size 1100x760 --script $place/script 2>&1 | grep -v '^DISPLAY='
kill $sp
