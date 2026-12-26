# many.sh FROM TO: which programs differ from Chromium
for i in $(seq $1 $2); do node ../flow.js $i 60 > p$i.js; done
node chr.js $(seq -f 'p%g.js' $1 $2)
one() { i=$1; timeout 20 ../jsrun p$i.js | grep -v ^END$ > b$i.txt; for k in $(diff a$i.txt b$i.txt | grep '^<' | cut -d' ' -f2); do echo "$i $k $(sed -n "$((k+4))p" p$i.js | wc -c)"; done; }
export -f one; seq $1 $2 | xargs -P 3 -I{} bash -c 'one {}' | sort -k3n
