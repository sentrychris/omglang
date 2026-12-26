# m.sh SPECS COUNT SEED: SPEC is KIND:GROUP, e.g. t:s ; all four at a time
cd /tmp/w/al; one(){ f=$(echo $1 | tr ':' '_'); ./ref $3 $2 $1 $f.bin; ./our $f.bin > $f.txt; p=$(./plain $f.bin $f.pl); ./our $f.pl > $f.ptxt; echo "$1 ours=mGBA $(tail -1 $f.txt); $p; ours=plain $(tail -1 $f.ptxt)"; }; export -f one
echo $1 | tr ' ' '\n' | xargs -P4 -I{} bash -c "one {} ${2:-50} ${3:-1}"
