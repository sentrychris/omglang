# go.sh SEED FRAMES EVERY GAME... : each GBA game with random buttons beside mGBA
export S=$1 FR=$2 EV=$3; shift 3; cd /tmp/w/ga
one() { g=/tmp/roms/hbgba/$1.gba; t=$(mktemp /tmp/w/ga/o/x.XXXX); timeout 100 ./ref "$g" $FR $EV $S $t >/dev/null 2>&1 || echo "$1 ref-failed"; echo "$1 $(timeout 100 ./our "$g" $FR $EV $S $t 2>&1 | tail -1)"; rm $t; }
export -f one; printf '%s\n' "$@" | xargs -P${P:-4} -I{} bash -c 'one "{}"'
