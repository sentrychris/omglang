# rn.sh SEED FRAMES SHOTS GAME... : the same with the new core
export S=$1 FR=$2 F=$3; shift 3
one() { g=/tmp/roms/hbgb/$1.gb; n=$1; T=$(mktemp -d /tmp/w/cb/rp/x.XXXX)
 timeout 60 ./${B:-solo_n} "$g" "$g" $FR $T/p r$S r$((S+100)) $F >/dev/null 2>$T/e || echo "$n ours-failed $(head -c 200 $T/e)"
 NOCABLE=1 timeout 100 ./refpair_l "$g" "$g" $FR $T/q r$S r$((S+100)) $F >/dev/null 2>&1 || echo "$n ref-failed"
 python3 -I rp.py $T $F "$n"; rm -r $T; }
export -f one; printf '%s\n' "$@" | xargs -P4 -I{} bash -c 'one "{}"'
