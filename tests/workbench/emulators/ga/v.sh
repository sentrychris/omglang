# v.sh SEED FRAMES EVERY GAME...: keeps both pictures in o/GAME.a (ours) and o/GAME.b (mGBA)
export S=$1 FR=$2 EV=$3; shift 3; cd /tmp/w/ga
one() { ./ref /tmp/roms/hbgba/$1.gba $FR $EV $S o/$1.b; echo "$1 $(./dump /tmp/roms/hbgba/$1.gba $FR $EV $S o/$1.b o/$1.a | cut -c1-300)"; }
export -f one; printf '%s\n' "$@" | xargs -P4 -I{} bash -c 'one "{}"'
