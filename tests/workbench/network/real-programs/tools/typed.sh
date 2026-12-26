# typed.sh <img> <secs after> <qemu opts...> -- line... : boot, type the lines, print what the terminal and [NET] say
IMG=$1; S=$2; shift 2; O=(); while [ "$1" != "--" ]; do O+=("$1"); shift; done; shift
L=$(mktemp /tmp/os/typed.XXXX); rm -f $L.mon; mkfifo $L.mon
qemu-system-x86_64 -m 256M -display none -vga std -snapshot -drive format=raw,file=$IMG -fw_cfg "name=opt/omgos/cmdline,string=console=serial ${CMDLINE:-}" -serial file:$L -monitor stdio "${O[@]}" < $L.mon > $L.out 2>&1 & Q=$!
exec 8> $L.mon
for t in $(seq 400); do grep -q "Desktop ready" $L && break; sleep 0.1; done
sleep ${PRE:-3}
key() { local c="$1"; case "$c" in " ") c=spc;; "=") c=equal;; .) c=dot;; /) c=slash;; -) c=minus;; :) c=shift-semicolon;; [A-Z]) c=shift-${c,,};; ">") c=shift-dot;; "|") c=shift-backslash;; "&") c=shift-7;; esac; echo "sendkey $c" >&8; sleep 0.03; }
for l in "$@"; do if [ "${l:0:1}" = "!" ]; then echo "${l:1}" >&8; sleep $S; continue; fi; for ((i=0;i<${#l};i++)); do key "${l:i:1}"; done; echo "sendkey ret" >&8; if [ -n "$ENDS" ]; then for t in $(seq $S); do sleep 1; grep -q "^\[TERM\] $ENDS" $L && break; done; else sleep $S; fi; done
kill -9 $Q; wait $Q 2>/dev/null; exec 8>&-; tr -d '\r' < $L | grep -a "SELFTEST\] \(FAIL\|RESULT\)\|\[NET\]\|\[TERM\]\|PANIC\|FAULT\|TASK" | tail -${T:-80}; cat $L.out | grep -v "sendkey\|QEMU\|^$" | head -5; echo "log $L"
