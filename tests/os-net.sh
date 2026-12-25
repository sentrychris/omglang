#!/bin/bash
# OMG-OS on a network (tools/os/kernel/net.omg and what is above it).
#
# Nothing here needs, or talks to, another computer. There are two kinds of
# network:
#
#   1. QEMU's own (-netdev user): the machine gets an address from it by DHCP
#      and pings the gateway, which is QEMU itself, with a command typed on the
#      keyboard.
#   2. A program in tests/os-net/, connected straight to the machine's network
#      card. It plays the rest of the network, and also loses, damages and
#      forges packets. It prints "ok <check>" or "FAIL <check>: <why>".
#
# Skipped where qemu-system-x86_64 is not installed, unless
# OMG_OS_REQUIRE_QEMU=1 (which CI sets), when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSN_W="$TMPDIR_TEST/os-net"
OSN_QEMU="${QEMU:-qemu-system-x86_64}"
OSN_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-60}"
mkdir -p "$OSN_W"

# osn_wait <file> <pattern>: wait until the file has a line that matches.
osn_wait() {
    local i
    for ((i = 0; i < OSN_TIMEOUT * 10; i++)); do
        grep -q -- "$2" "$1" 2>/dev/null && return 0
        sleep 0.1
    done
    return 1
}

# osn_peer <name> <card> <options>: boot a machine with this network card whose
# cable ends in tests/os-net/<name>.omg, and wait for that program to finish.
osn_peer() {
    local name="$1" card="$2" options="$3" run="$OSN_W/$1-$2" port peer qemu i
    timeout $((OSN_TIMEOUT * 2)) "$OSN_W/$name" > "$run.out" 2>&1 &
    peer=$!
    osn_wait "$run.out" '^port '
    port=$(sed -n 's/^port //p' "$run.out" | tr -d '\r')
    "$OSN_QEMU" -m 128M -display none -snapshot \
        -drive "format=raw,file=$OSN_W/omgos.img" -serial "file:$run.log" \
        -fw_cfg "name=opt/omgos/cmdline,string=$options" \
        -netdev "socket,id=n0,connect=127.0.0.1:$port" -device "$card,netdev=n0" \
        > "$run.qemu" 2>&1 &
    qemu=$!
    wait "$peer"
    kill "$qemu" 2>/dev/null
    wait "$qemu" 2>/dev/null
    return 0
}

# Turn what the program printed into results.
osn_report() {
    local run="$OSN_W/$1-$2" line finished=0
    while IFS= read -r line; do
        line="${line%$'\r'}"
        case "$line" in
            "ok "*) pass "${line#ok }" ;;
            "FAIL "*) fail "${line#FAIL }" ;;
            "done") finished=1 ;;
        esac
    done < "$run.out"
    if [ "$finished" = 0 ]; then
        fail "the test ran to its end" "$(tail -n 5 "$run.out") $(cat "$run.qemu") $(tail -n 5 "$run.log" | tr -d '\r')"
    fi
    assert_eq "no task was stopped and nothing panicked" "" \
        "$(grep '^\[FAULT\] .* in task \|^\[PANIC\]' "$run.log" | tr -d '\r')"
}

if ! command -v "$OSN_QEMU" >/dev/null 2>&1; then
    section "OMG-OS: network"
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $OSN_QEMU was not found"
    else
        echo "  (skipped: qemu-system-x86_64 is not installed)"
    fi
else

section "OMG-OS: on QEMU's network"

osn_build=$("$OMG_NATIVE" --build tools/os/build_os.omg "$OSN_W/build_os" 2>&1 \
    && cp -r tools/os/kernel "$OSN_W/kernel" \
    && "$OSN_W/build_os" "$OSN_W/omgos" 2>&1)
assert_contains "the disk image builds" "OMG-OS Image Build Complete" "$osn_build"
for osn_peer_name in peer_ip peer_tcp; do
    osn_build=$("$OMG_NATIVE" --build "tests/os-net/$osn_peer_name.omg" "$OSN_W/$osn_peer_name" 2>&1)
    assert_contains "the test network $osn_peer_name builds" "built:" "$osn_build"
done

# The other machines run while this one is driven from here.
(osn_peer peer_ip e1000 "net=echo") &
osn_jobs=$!
(osn_peer peer_tcp e1000e "net=echo") &
osn_jobs="$osn_jobs $!"

trap '' PIPE
OSN_LOG="$OSN_W/user.log"
: > "$OSN_LOG"
mkfifo "$OSN_W/user.mon"
"$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/omgos.img" \
    -serial "file:$OSN_LOG" -monitor stdio \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -netdev user,id=n0 -device e1000e,netdev=n0 \
    < "$OSN_W/user.mon" > "$OSN_W/user.out" 2>&1 &
osn_pid=$!
exec 8> "$OSN_W/user.mon"

osn_type() {
    local i ch
    for ((i = 0; i < ${#1}; i++)); do
        ch="${1:$i:1}"
        case "$ch" in
            ' ') ch=spc ;;
            '.') ch=dot ;;
        esac
        echo "sendkey $ch 20" >&8 2>/dev/null
        sleep 0.05
    done
    echo "sendkey ret 20" >&8 2>/dev/null
}

osn_wait "$OSN_LOG" '^\[OMG-OS\] Desktop ready'
osn_wait "$OSN_LOG" '^\[NET\] address 10.0.2.15 mask 255.255.255.0 gateway 10.0.2.2 dns 10.0.2.3 lease 86400 s'
assert_eq "gets its address, gateway and DNS server by DHCP" "0" "$?"
osn_type "ping 10.0.2.2 3"
osn_wait "$OSN_LOG" '^\[TERM\] 3 sent, 3 answered'
assert_eq "ping, typed in the terminal, reaches the gateway" "0" "$?"
osn_type "net"
osn_wait "$OSN_LOG" '^\[TERM\] Address 10.0.2.15 mask'
assert_eq "net shows the address" "0" "$?"
echo quit >&8 2>/dev/null
exec 8>&-
wait "$osn_pid"
trap - PIPE

wait $osn_jobs

section "OMG-OS: ARP, IP, ICMP, UDP and DHCP against a hostile network"
osn_report peer_ip e1000

section "OMG-OS: TCP against a clumsy and a hostile machine"
osn_report peer_tcp e1000e
fi
