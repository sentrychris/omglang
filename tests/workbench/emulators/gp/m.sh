cd /tmp/w/gp; /tmp/w/tcr/bin/omg --build our.omg our | grep -v ^built
for k in $1; do ./ref ${3:-100} ${2:-60} $k $k.bin; echo "$k $(./our $k.bin | tail -${4:-1} | cut -c1-150)"; done
