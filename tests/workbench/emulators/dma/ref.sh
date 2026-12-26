# ref.sh ROM FRAME LINE
cd /tmp/w/cb; DBG=1 NOCABLE=1 ./refpair_y ../dma/r/$1 ../dma/r/$1 $(($2+2)) oo/y "" "" 999 | grep "^$2 .* line $3 "
