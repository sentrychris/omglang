#!/bin/bash
# Measure OMG OS performance: a microbenchmark (osbench.omg) and a loopback TCP
# test (netbench.omg) run inside OMG OS in QEMU, beside the same static ELFs on
# the Linux this script runs on, and the machine's idle memory. Prints Markdown.
#
#   benchmarks/os/perf.sh
#
# The two columns are NOT the same machine: OMG OS is emulated by QEMU with no
# KVM (TCG), Linux is this host, native. Read the OMG OS column on its own and
# the Linux column as a rough ceiling, not a head-to-head; a same-QEMU Linux
# needs a kernel image this environment does not have. Each OMG OS number is one
# run; each Linux number is the best of three. Needs qemu-system-x86_64; without
# it only the Linux column is printed.
set -u
cd "$(dirname "$0")/../.."
OMG="${OMG_NATIVE:-bin/omg}"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"; [ -n "${QPID:-}" ] && kill "$QPID" 2>/dev/null' EXIT

build_raw() { { cat tests/fixtures/os/rawlib.omg; tail -n +2 "benchmarks/os/$1.omg"; } > "$WORK/$1.omg"; "$OMG" --build --raw "$WORK/$1.omg" "$WORK/$1" >/dev/null 2>&1; }
build_raw osbench || { echo "osbench did not build"; exit 1; }
build_raw netbench || { echo "netbench did not build"; exit 1; }

# The Linux reference: best of three, keyed by metric name.
declare -A LIN
host_run() {
    local name val
    while IFS='=' read -r name val; do
        name=$(echo "$name" | sed 's/ *$//'); val=$(echo "$val" | awk '{print $1}')
        case "${name:-}" in ""|osbench*|net\ done) continue;; esac
        [[ "$val" =~ ^[0-9]+$ ]] || continue
        if [ -z "${LIN[$name]:-}" ] || [ "$val" -lt "${LIN[$name]}" ]; then LIN[$name]=$val; fi
    done < <(cd "$WORK" && ./osbench 2>/dev/null; cd "$WORK" && ./netbench 2>/dev/null)
}
for r in 1 2 3; do host_run; done

# OMG OS: build an image with both programs on it, boot, run them, read serial.
declare -A OS
MEMLINE=""
if command -v qemu-system-x86_64 >/dev/null 2>&1; then
    "$OMG" --build tools/os/build_os.omg "$WORK/build_os" >/dev/null 2>&1
    cp -r tools/os/kernel "$WORK/kernel"        # build_os finds the kernel beside itself
    "$WORK/build_os" --add "$WORK/osbench=bin/osbench" --add "$WORK/netbench=bin/netbench" "$WORK/os" >/dev/null 2>&1
    LOG="$WORK/os.log"; MON="$WORK/os.mon"; : > "$LOG"; mkfifo "$MON"
    qemu-system-x86_64 -m 128M -display none -serial "file:$LOG" -monitor stdio \
        -drive "format=raw,file=$WORK/os.img" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" < "$MON" > /dev/null 2>&1 &
    QPID=$!; exec 9> "$MON"
    typ() { local c; for c in $(echo "$1" | sed 's/./& /g'); do echo "sendkey $c 20" >&9; sleep 0.04; done; echo "sendkey ret 20" >&9; }
    waitfor() { local i; for ((i=0;i<$2;i++)); do grep -aq "$1" "$LOG" && return 0; grep -aq '^\[PANIC\]' "$LOG" && return 1; kill -0 "$QPID" 2>/dev/null || return 1; sleep 0.1; done; }
    waitfor 'Console ready' 1500; sleep 0.5
    typ mem; sleep 2
    typ osbench; waitfor 'osbench done' 2000; sleep 0.3
    typ netbench; waitfor 'net done' 2000; sleep 0.3
    while IFS='=' read -r name val; do
        name=$(echo "$name" | sed 's/ *$//'); val=$(echo "$val" | awk '{print $1}')
        case "${name:-}" in ""|osbench*|net\ done) continue;; esac
        [[ "$val" =~ ^[0-9]+$ ]] || continue
        OS[$name]=$val
    done < <(tr -d '\r' < "$LOG" | awk '/\[TERM\] omg@bare:\/\$ (osbench|netbench)$/{on=1;next} /^\[TERM\] omg@bare:/{on=0} on&&/^\[TERM\] /{print substr($0,8)}')
    MEMLINE=$(tr -d '\r' < "$LOG" | grep -a 'Physical RAM:\|Kernel Heap:' | sed 's/^\[TERM\] //' | head -2)
    echo quit >&9; kill "$QPID" 2>/dev/null; wait "$QPID" 2>/dev/null; QPID=
fi

echo "## OMG OS performance"
echo
echo "Measured on: $(uname -sm), QEMU $(qemu-system-x86_64 --version 2>/dev/null | head -1 | awk '{print $4}'), no KVM."
echo
[ -n "$MEMLINE" ] && { echo "Idle memory:"; echo; echo "$MEMLINE" | sed 's/^/    /'; echo; }
echo "| Metric | OMG OS (QEMU, TCG) | Linux (this host, native) |"
echo "| ------ | -----------------: | ------------------------: |"
order=("syscall getpid ns" "process create+reap ns" "program start fork+exec ns" "pipe round trip ns" "context switch ns" "sleep 1ms overshoot ns" "disk write MB/s" "disk read MB/s" "loopback TCP MB/s")
for m in "${order[@]}"; do
    printf '| %s | %s | %s |\n' "$m" "${OS[$m]:-n/a}" "${LIN[$m]:-n/a}"
done
echo
