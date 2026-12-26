# why.sh SEED...: the first difference of each, with what came before it
cd /tmp/w/dom; for s in "$@"; do echo "== $s"; cmp -s g/$s.c g/$s.o && { echo same; continue; }; diff g/$s.c g/$s.o | head -${N:-5} | cut -c1-${W:-330}; l=$(diff g/$s.c g/$s.o | head -1 | grep -oE '^[0-9]+'); head -${l:-1} g/$s.c | tail -${B:-6} | cut -c1-300; done
