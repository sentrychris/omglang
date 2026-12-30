#!/bin/bash
# fz.sh SEED SECONDS WAYS [options]: the fuzzer of the repository with the newest toolchain
cd /home/user/omglang; S=$1; T=$2; W=$3; shift 3; N=$(readlink -f /tmp/tc3)
mkdir -p /tmp/w/fz$S; [ -n "$BIN" ] || { BIN=/tmp/w/fz$S/fuzz; $N/omg --build tests/fuzz/fuzz.omg $BIN >/dev/null || exit 1; }
exec $BIN programs --seed $S --count 100000 --seconds $T --ways $W --dir /tmp/w/fz$S/d --omg $N/omg "$@"
