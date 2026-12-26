#!/bin/bash
# print.sh NAME [drive options] : up to the key Print, on a copy on write of the image
W=/tmp/audit/pr/$1; mkdir -p "$W"; LOG=$W/log; rm -f "$W/monitor"; mkfifo "$W/monitor"; : > "$LOG"
opts=${2:-}
cp --sparse=always ${IMG:-/tmp/audit/pr/os.img} $W/os.img; rm -f $W/slow; export SLOW_ON=$W/slow SLOW_MS=${2:-0}; opts=; LD_PRELOAD=/tmp/audit/pr/slow.so qemu-system-x86_64 -m 256M -display none -vga std -drive "format=raw,file=$W/os.img$opts" ${EXTRA:-} -device intel-hda -device hda-output -serial "file:$LOG" -monitor stdio < "$W/monitor" > "$W/qemu.out" 2>&1 &
PID=$!
exec 9> "$W/monitor"
until_() { local i; for ((i=0;i<${2:-900};i++)); do grep -q "test: $1" "$LOG" && return 0; kill -0 $PID 2>/dev/null || return 1; sleep 0.1; done; return 1; }
keys() { for k in "$@"; do echo "sendkey $k 20" >&9; sleep 0.05; done; }
finish() { rm -f $W/slow; echo "$NAME $*"; echo "screendump $W/screen.ppm" >&9; sleep 1; echo quit >&9; exec 9>&-; wait $PID 2>/dev/null; exit; }
NAME=$1
until_ login || finish "no login"; keys a d a tab tab e n g i n e tab e n g i n e ret
until_ desktop || finish "no desktop"; keys meta_l
until_ launcher || finish "no launcher"; keys s e t t ret
until_ settings || finish "no settings"; until_ editor || finish "no editor"
touch $W/slow
[ -n "${BEFORE:-}" ] && sleep "$BEFORE"
keys w r i t t e n spc shift-h e r e ret ctrl-s
T0=$(date +%s%N); until_ saved 300 || finish "NOT SAVED"
echo "saved after $(( ($(date +%s%N)-T0)/1000000 )) ms"; echo "info blockstats" >&9; keys print
T0=$(date +%s%N); (for i in $(seq 1 14); do sleep 3; echo "screendump $W/s$i.ppm" >&9; done) & until_ pictured 900 && { echo "pictured after $(( ($(date +%s%N)-T0)/1000000 )) ms"; finish "good"; }
finish "BAD: no picture in 90 s"
