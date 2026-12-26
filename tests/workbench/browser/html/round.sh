# round.sh FROM TO COUNT KIND: random HTML, several lots at the same time
cd /tmp/w/h5; export NODE_PATH=$(npm root -g)
one() { node tool/gen.js $1 $2 $3 q$1.json; node tool/chr.js q$1.json q$1.chr.json; python3 tool/cmp.py q$1.json q$1.chr.json 4 q$1 > q$1.txt; }
export -f one; seq $1 $2 | xargs -P 4 -I{} bash -c "one {} $3 $4"
for i in $(seq $1 $2); do head -1 q$i.txt; done | awk '{a+=$1; b+=$3} END {print a, "cases", b, "differ"}'
