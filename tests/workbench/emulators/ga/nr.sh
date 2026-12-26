# nr.sh SEED FRAMES WINDOW GAME... : all pictures of both, compared with those near in time
export S=$1 FR=$2 W=$3; shift 3; cd /tmp/w/ga
one() { g=/tmp/roms/hbgba/$1.gba; t=$(mktemp -d /dev/shm/ga.XXXX); timeout 100 ./ref "$g" $FR 1 $S $t/b; timeout 100 ./all "$g" $FR 1 $S $t/a >/dev/null; echo "$1 $(./near $t/a $t/b $W)"; rm -r $t; }
export -f one; printf '%s\n' "$@" | xargs -P4 -I{} bash -c 'one "{}"'
