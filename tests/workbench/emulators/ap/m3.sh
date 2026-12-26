cd /tmp/w/ap; /tmp/w/tcr/bin/omg --build our.omg our | grep -v ^built
for k in $1; do ./ref ${3:-100} ${2:-60} $k $k.bin; m=$(./our $k.bin | tail -1); p=$(./plain $k.bin $k.pl); echo "$k ours and mGBA: $m; $p; ours and plain: $(./our $k.pl | tail -1)"; done
