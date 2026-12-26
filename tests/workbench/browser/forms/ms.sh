# ms.sh SEED [STEPS] [LINES]: made-up rules with :mser and the like, a mouse and keys, in both browsers
export NODE_PATH=$(npm root -g); cd /tmp/w/idl; node tool/ms.js $1 ${2:-30} || exit 1
t=/tmp/w/geo/desk.d; rm -rf $t; mkdir -p $t/home $t/run; cd /tmp/w/psl
env -u XDG_DATA_HOME HOME=$t/home XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere XDG_RUNTIME_DIR=$t/run OMG_FONTS=$PWD/tools/draw/fonts /tmp/w/memo/desk --size 1100x760 --script /tmp/w/idl/hv/script 2>&1 | grep -v '^DISPLAY=' > /tmp/w/idl/hv/b.txt
cd /tmp/w/idl/hv; diff <(grep -v ' 970 630 \| 0 0 0 0 0 0 0 0 0 ' a.txt) <(grep -v ' 970 630 ' b.txt) > d.txt; head -${3:-8} d.txt | cut -c1-230; echo "seed $1: $(wc -l < a.txt) lines, $(grep -c '^[<>]' d.txt) differ"
