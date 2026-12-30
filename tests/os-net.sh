#!/bin/bash
# OMG-OS on a network (tools/os/kernel/net.omg and what is above it).
#
# Nothing here needs, or talks to, another computer. There are two kinds of
# network:
#
#   1. QEMU's own (-netdev user): the machine gets an address from it by DHCP
#      and then, with commands typed on the keyboard, pings the gateway, which
#      is QEMU itself, and fetches a page from a web server on this computer.
#      A second machine runs programs that use the network, among them OMG's
#      own web server, which this computer then calls.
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

# osn_peer <name> <card> <options> [arguments]: boot a machine with this network
# card whose cable ends in tests/os-net/<name>.omg, and wait for that program to
# finish. The card usb:<kind> is an adapter that tests/os-net/usb_adapter.omg imitates.
osn_peer() {
    local name="$1" card="$2" options="$3" run port peer qemu i adapter="" cable
    run=$(osn_run "$1" "$2")
    shift 3
    timeout $((OSN_TIMEOUT * 4)) "$OSN_W/$name" "$@" > "$run.out" 2>&1 &
    peer=$!
    osn_wait "$run.out" '^port '
    port=$(sed -n 's/^port //p' "$run.out" | tr -d '\r')
    cable=(-netdev "socket,id=n0,connect=127.0.0.1:$port" -device "$card,netdev=n0")
    case "$card" in
        usb-net*) cable=(-nic none -device qemu-xhci "${cable[@]}") ;;
        usb:*)
            "$OSN_W/usb_adapter" "${card#usb:}" "$port" > "$run.usb" 2>&1 &
            adapter=$!
            osn_wait "$run.usb" '^port '
            port=$(sed -n 's/^port //p' "$run.usb" | tr -d '\r')
            cable=(-nic none -device qemu-xhci -chardev "socket,id=u0,nodelay=on,host=127.0.0.1,port=$port" -device usb-redir,chardev=u0)
            ;;
    esac
    "$OSN_QEMU" -m 128M -display none -snapshot \
        -drive "format=raw,file=$OSN_W/omgos.img" -serial "file:$run.log" \
        -fw_cfg "name=opt/omgos/cmdline,string=$options" "${cable[@]}" \
        > "$run.qemu" 2>&1 &
    qemu=$!
    wait "$peer"
    kill "$qemu" $adapter 2>/dev/null
    wait "$qemu" $adapter 2>/dev/null
    return 0
}

# Where all that belongs to one of these machines is. A log that GitHub is to keep
# must not have a colon in its name.
osn_run() { echo "$OSN_W/$1-${2//:/-}"; }

# Turn what the program printed into results.
osn_report() {
    local run line finished=0
    run=$(osn_run "$1" "$2")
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
        "$(grep '^\[FAULT\] .* in task \|^\[PANIC\]\|BUG:' "$run.log" | tr -d '\r')"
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
for osn_peer_name in peer_ip peer_ip6 peer_frag peer_tcp peer_rest peer_addr peer_fire peer_hear; do
    osn_build=$("$OMG_NATIVE" --build "tests/os-net/$osn_peer_name.omg" "$OSN_W/$osn_peer_name" 2>&1)
    assert_contains "the test network $osn_peer_name builds" "built:" "$osn_build"
done

# Type a line on the keyboard of the machine whose monitor is file
# descriptor 8. ^ is Ctrl+C.
osn_type() {
    local i ch
    for ((i = 0; i < ${#1}; i++)); do
        ch="${1:$i:1}"
        case "$ch" in
            ' ') ch=spc ;;
            '.') ch=dot ;;
            '/') ch=slash ;;
            '-') ch=minus ;;
            '_') ch=shift-minus ;;
            ':') ch=shift-semicolon ;;
            '&') ch=shift-7 ;;
            '^') echo "sendkey ctrl-c 20" >&8 2>/dev/null; return ;;
        esac
        echo "sendkey $ch 20" >&8 2>/dev/null
        sleep 0.04
    done
    echo "sendkey ret 20" >&8 2>/dev/null
}

# osn_times <n> <file> <pattern>: wait until n lines match.
osn_times() {
    local i
    for ((i = 0; i < OSN_TIMEOUT * 10; i++)); do
        [ "$(grep -c -- "$3" "$2" 2>/dev/null)" -ge "$1" ] && return 0
        sleep 0.1
    done
    return 1
}

# osn_later <function> <argument>...: a machine that needs nobody but itself.
# osn_begin, below, runs these a few at a time, beside the two that are driven from
# here. All at once would be twenty machines, and then those of other suites do not get
# done in time on a computer with four processors.
osn_work=()
osn_later() { osn_work+=("$(printf '%q ' "$@")"); }
osn_worker() {
    local i
    for i in "${!osn_work[@]}"; do
        (set -C; : > "$OSN_W/taken.$i") 2>/dev/null || continue
        (eval "${osn_work[$i]}")
    done
}
osn_begin() {
    local i
    osn_jobs=""
    for ((i = 0; i < $(test_jobs) + 2; i++)); do
        osn_worker &
        osn_jobs="$osn_jobs $!"
    done
}

osn_later osn_peer peer_ip e1000 "net=echo"
osn_later osn_peer peer_tcp e1000e "net=echo"
osn_later osn_peer peer_ip6 e1000e "net=echo"
osn_later osn_peer peer_frag e1000e "net=echo"
osn_later osn_peer peer_tcp e1000 "net=echo" six
# The card of virtual machines, in the dialect of the standard and in the older one.
osn_later osn_peer peer_ip virtio-net-pci,disable-legacy=on "net=echo"
osn_later osn_peer peer_tcp virtio-net-pci,disable-modern=on "net=echo"

# And cards of real computers: Realtek's with rings, Intel's for servers.
osn_later osn_peer peer_ip rtl8139 "net=echo" small
osn_later osn_peer peer_tcp igb "net=echo"
osn_later osn_peer peer_rest e1000e "net=echo"

# osn_cables: a machine with two cards. The cable is in the second, and later in the
# first.
osn_cables() {
    local run="$OSN_W/cables" qemu
    trap '' PIPE
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/omgos.img" \
        -serial "file:$run.log" -monitor stdio \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -netdev user,id=n0 -device rtl8139,netdev=n0,id=one,mac=52:54:00:00:00:01 \
        -netdev user,id=n1 -device igb,netdev=n1,id=two,mac=52:54:00:00:00:02 \
        < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    echo "set_link one off" >&8
    osn_wait "$run.log" '^\[OMG-OS\] Network: .* card 2 of 2'
    osn_wait "$run.log" '^\[NET\] address 10\.'
    osn_wait "$run.log" '^\[NET\] address fe80:'
    echo "set_link two off" >&8
    echo "set_link one on" >&8
    osn_times 2 "$run.log" '^\[OMG-OS\] Network: .* card 1 of 2'
    osn_times 2 "$run.log" '^\[NET\] address 10\.'
    osn_times 2 "$run.log" '^\[NET\] address fe80:'
    osn_type "ping 10.0.2.2"
    osn_wait "$run.log" '^\[TERM\] 4 sent, '
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_later osn_cables

# osn_deaf: a machine whose card does not interrupt.
osn_deaf() {
    local run="$OSN_W/deaf" qemu
    trap '' PIPE
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/omgos.img" \
        -serial "file:$run.log" -monitor stdio \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial net=deaf" \
        -netdev user,id=n0 -device e1000e,netdev=n0 \
        < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_wait "$run.log" '^\[NET\] address 10\.'
    osn_type "ping 10.0.2.2"
    osn_wait "$run.log" '^\[TERM\] 4 sent, '
    osn_type "ping 10.0.2.2"
    osn_times 2 "$run.log" '^\[TERM\] 4 sent, '
    osn_type "ping 10.0.2.2"
    osn_times 3 "$run.log" '^\[TERM\] 4 sent, '
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_later osn_deaf

# Adapters on USB: QEMU's own one, which speaks RNDIS too, and some that a program
# imitates.
osn_build=$("$OMG_NATIVE" --build tests/os-net/usb_adapter.omg "$OSN_W/usb_adapter" 2>&1)
assert_contains "the adapter that is a program builds" "built:" "$osn_build"
osn_later osn_peer peer_ip usb-net "net=echo net=rndis"
osn_later osn_peer peer_tcp usb:ncm "net=echo"
osn_later osn_peer peer_frag usb:maker "net=echo"
osn_later osn_peer peer_rest usb:ncm "net=echo"
osn_later osn_peer peer_ip usb:bad "net=echo"

# osn_phone: a machine without a card gets its connection from a phone, whose own goes
# away for a while. Then somebody plugs in an adapter and takes the phone away, and in the
# end the adapter too. The phone's network is QEMU's, through a hub.
osn_phone() {
    local run="$OSN_W/phone" qemu phone port cable
    trap '' PIPE
    mkfifo "$run.mon"
    cable=$((12000 + ($$ * 13 + RANDOM) % 7000))    # the peers take theirs above 20000
    "$OSN_W/usb_adapter" rndis "$cable" > "$run.usb" 2>&1 &
    phone=$!
    osn_wait "$run.usb" '^port '
    port=$(sed -n 's/^port //p' "$run.usb" | tr -d '\r')
    "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/omgos.img" \
        -serial "file:$run.log" -monitor stdio -nic none \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" -device qemu-xhci,id=usb \
        -chardev "socket,id=u0,nodelay=on,host=127.0.0.1,port=$port" -device usb-redir,chardev=u0,id=phone \
        -netdev user,id=n0 -netdev hubport,hubid=1,id=h0,netdev=n0 \
        -netdev "socket,id=n1,listen=127.0.0.1:$cable" -netdev hubport,hubid=1,id=h1,netdev=n1 \
        -netdev user,id=n2 < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[NET\] address 10\.'
    osn_type "ping 10.0.2.2"
    osn_wait "$run.log" '^\[TERM\] 4 sent, '
    kill -USR1 "$phone"
    osn_wait "$run.log" '^\[NET\] address given up'
    kill -USR1 "$phone"
    osn_times 2 "$run.log" '^\[NET\] address 10\.'
    # What is on its way fails, but nothing after that.
    kill -USR2 "$phone"
    osn_type "ping 10.0.2.2"
    osn_times 2 "$run.log" '^\[TERM\] 4 sent, '
    osn_wait "$run.usb" '^cleared 130'
    osn_wait "$run.usb" '^cleared 2'
    osn_type "ping 10.0.2.2 3"
    osn_wait "$run.log" '^\[TERM\] 3 sent, '
    echo "device_add usb-net,netdev=n2,id=adapter,mac=52:54:00:00:00:07" >&8
    osn_times 2 "$run.log" 'network adapter$\|network adapter.$'
    echo "device_del phone" >&8
    osn_times 2 "$run.log" '^\[NET\] address given up'
    osn_times 3 "$run.log" '^\[NET\] address 10\.'
    osn_type "ping 10.0.2.2 2"
    osn_wait "$run.log" '^\[TERM\] 2 sent, '
    echo "device_del adapter" >&8
    osn_times 3 "$run.log" '^\[NET\] address given up'
    osn_type "net"
    osn_wait "$run.log" '^\[TERM\] No network card'
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
    kill "$phone" 2>/dev/null
}
osn_later osn_phone

# osn_first: a machine without any card, and then somebody plugs one in.
osn_first() {
    local run="$OSN_W/first" qemu
    trap '' PIPE
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/omgos.img" \
        -serial "file:$run.log" -monitor stdio -nic none -device qemu-xhci,id=usb -netdev user,id=n0 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    echo "device_add usb-net,netdev=n0,id=adapter,mac=52:54:00:00:00:07" >&8
    osn_wait "$run.log" '^\[NET\] address 10\.'
    osn_type "ping 10.0.2.2"
    osn_wait "$run.log" '^\[TERM\] 4 sent, '
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_later osn_first

# osn_wifi: a machine whose only way out is an adapter for Wi-Fi, which a program imitates
# (tests/fixtures/os/usb_wifi.omg), with an access point that is one too. It does not have to
# be told that keys are new, that the access point was switched off, or that somebody has
# pulled out the adapter and put it in again.
osn_wifi() {
    local run="$OSN_W/wifi" qemu adapter="" port point i
    trap '' PIPE
    mkfifo "$run.mon" "$run.do"
    port=$((12000 + ($$ * 17 + RANDOM) % 7000))
    "$OSN_QEMU" -m 256M -display none -snapshot -drive "format=raw,file=$OSN_W/wifi-disk.img" \
        -serial "file:$run.log" -monitor stdio -nic none -device qemu-xhci,id=usb \
        -chardev "socket,id=c1,server=on,wait=off,path=$run.1.sock" -chardev "socket,id=c2,server=on,wait=off,path=$run.2.sock" \
        -device usb-redir,chardev=c1,id=adapter,bus=usb.0 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    for point in 1 2; do
        for i in $(seq 100); do [ -S "$run.$point.sock" ] && break; sleep 0.1; done
        "$OSN_W/usb_wifi" "$run.$point.sock" $((port + point)) quiet > "$run.$point.usb" 2>&1 &
        adapter="$adapter $!"
    done
    "$OSN_W/wifi-point" $((port + 1)) Home wpa2/wpa3 "a good password" 6 < "$run.do" > "$run.point" 2>&1 &
    exec 7> "$run.do"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_type "sh /check/wifi.sh"
    osn_wait "$run.log" '^\[NET\] address 192\.168\.7\.50'
    osn_type "ping 192.168.7.1"
    osn_wait "$run.log" '^\[TERM\] 4 sent, '
    osn_type "flood 192.168.7.1 3"
    osn_wait "$run.log" '^\[TERM\] and after that'
    echo renew >&7
    osn_wait "$run.point" 'has the new keys for everybody'
    osn_type "ping 192.168.7.1 3"
    osn_wait "$run.log" '^\[TERM\] 3 sent, '
    echo off >&7
    osn_wait "$run.log" '^\[NET\] address given up'
    echo on >&7
    osn_times 2 "$run.log" '^\[NET\] address 192\.168\.7\.50'
    echo end >&7
    exec 7>&-
    echo "device_del adapter" >&8
    osn_times 2 "$run.log" '^\[NET\] address given up'
    mkfifo "$run.again"
    "$OSN_W/wifi-point" $((port + 2)) Home wpa2/wpa3 "a good password" 11 < "$run.again" > "$run.point2" 2>&1 &
    exec 7> "$run.again"
    echo "device_add usb-redir,chardev=c2,id=other,bus=usb.0" >&8
    osn_times 3 "$run.log" '^\[NET\] address 192\.168\.7\.50'
    osn_type "ping 192.168.7.1 2"
    osn_wait "$run.log" '^\[TERM\] 2 sent, '
    osn_type "omg-wifi"
    osn_wait "$run.log" '^\[TERM\] \* Home'
    echo quit >&8 2>/dev/null
    exec 8>&- 7>&-
    wait "$qemu"
    kill $adapter 2>/dev/null
}
osn_later osn_wifi

# osn_bluetooth: a machine with an adapter for Bluetooth as in many notebooks, which a program imitates
# (tests/fixtures/os/usb_bluetooth.omg), with a keyboard and a mouse near it. The adapter has to be given its program.
# Then somebody types on that keyboard, pulls the adapter out and puts it in again.
osn_bluetooth() {
    local run="$OSN_W/bluetooth" qemu adapter="" n i
    trap '' PIPE
    mkfifo "$run.mon"
    mkdir "$run.room"
    printf '%s\n' "intel tools/bluetooth/firmware" "le C4:55:66:77:88:99 2 Small keyboard" "le C4:55:66:77:88:01 3 curve=0 wrong=mouse Mouse" > "$run.room/room"
    touch "$run.room/do" "$run.room/heard"
    "$OSN_QEMU" -m 256M -display none -snapshot -drive "format=raw,file=$OSN_W/bluetooth-disk.img" \
        -serial "file:$run.log" -monitor stdio -nic none -device qemu-xhci,id=usb \
        -chardev "socket,id=c1,server=on,wait=off,path=$run.1.sock" -chardev "socket,id=c2,server=on,wait=off,path=$run.2.sock" \
        -device usb-redir,chardev=c1,id=adapter,bus=usb.0 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    for n in 1 2; do
        for i in $(seq 100); do [ -S "$run.$n.sock" ] && break; sleep 0.1; done
        "$OSN_W/usb_bluetooth" "$run.$n.sock" "$run.room" > "$run.$n.usb" 2>&1 &
        adapter="$adapter $!"
    done
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_type "sh /check/bluetooth.sh"
    osn_wait "$run.log" '^\[TERM\] Type [0-9]'
    sleep 1
    echo "1 person $(sed -n 's/^\[TERM\] Type \([0-9]*\) on.*/\1/p' "$run.log")" >> "$run.room/do"
    osn_wait "$run.log" '^\[TERM\] Seccomp:'
    echo "1 text ls /By_RADIO~" >> "$run.room/do"
    osn_wait "$run.log" '^\[TERM\] .*no such'
    echo "device_del adapter" >&8
    osn_type "sleep 3"
    osn_type "omg-bluetooth"
    osn_wait "$run.log" '^\[TERM\] There is no adapter'
    echo "device_add usb-redir,chardev=c2,id=other,bus=usb.0" >&8
    osn_times 2 "$run.room/heard" '^1: works'
    osn_times 2 "$run.room/heard" '^1: lights 0'
    echo "1 text ls /check~" >> "$run.room/do"
    osn_wait "$run.log" '^\[TERM\]   bluetooth.sh'
    osn_type "omg-bluetooth"
    osn_wait "$run.log" '^\[TERM\]   Small keyboard .*connected'
    sleep 1
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
    kill $adapter 2>/dev/null
}
osn_later osn_bluetooth

# osn_headphones: headphones are the only sound card of a machine, and something is played on them.
osn_headphones() {
    local run="$OSN_W/headphones" qemu adapter i
    trap '' PIPE
    mkfifo "$run.mon"
    mkdir "$run.room"
    printf '%s\n' plain "sound 66:77:88:99:AA:BB 3 late=180 loud=1 buttons=1 Headphones" > "$run.room/room"
    touch "$run.room/do" "$run.room/heard"
    "$OSN_QEMU" -m 256M -display none -snapshot -drive "format=raw,file=$OSN_W/bluetooth-disk.img" \
        -serial "file:$run.log" -monitor stdio -nic none -device qemu-xhci,id=usb \
        -chardev "socket,id=c1,server=on,wait=off,path=$run.sock" -device usb-redir,chardev=c1,id=adapter,bus=usb.0 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    for i in $(seq 100); do [ -S "$run.sock" ] && break; sleep 0.1; done
    "$OSN_W/usb_bluetooth" "$run.sock" "$run.room" > "$run.usb" 2>&1 &
    adapter=$!
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_type "sh /check/headphones.sh"
    osn_wait "$run.log" '^\[TERM\] That was all'
    # On a slow machine what was sent to the headphones is still on its way then.
    osn_wait "$run.room/heard" 'hears 400 Hz'
    osn_wait "$run.room/heard" 'has the volume 104'
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
    kill $adapter 2>/dev/null
}
osn_later osn_headphones


# A web server on this computer, which the machine sees as 10.0.2.2.
osn_build=$("$OMG_NATIVE" --build tools/site/http_server.omg "$OSN_W/http_server" 2>&1)
assert_contains "the web server builds" "built:" "$osn_build"
mkdir "$OSN_W/www"
{ echo "Hello from the host"; head -c 50000 /dev/zero | tr '\0' 'x'; } > "$OSN_W/www/page.txt"
for osn_try in 1 2 3 4 5; do
    osn_http_port=$((20000 + RANDOM % 12000))
    "$OSN_W/http_server" "$OSN_W/www" "$osn_http_port" --quiet > "$OSN_W/http.out" 2>&1 &
    osn_http=$!
    sleep 0.3
    kill -0 "$osn_http" 2>/dev/null && break
done

# What the programs are to be given to serve, and what is right about it.
head -c 600000 /dev/urandom > "$OSN_W/www/big.bin"
echo "for /etc" > "$OSN_W/motd"
printf '# only this\ndns 10.0.2.4\n' > "$OSN_W/network"
printf '# by hand\naddress 192.168.7.60/24\ngateway 192.168.7.1\ndns 9.9.9.9\naddress 2001:db8:7::60/64\ngateway fe80::1\ndns 2001:db8::53\n' > "$OSN_W/fixed"
osn_build=$("$OMG_NATIVE" --build tests/os-net/usock.omg "$OSN_W/usock" 2>&1)
assert_contains "a program that uses the network builds" "built:" "$osn_build"
for osn_p in usys udns; do
    osn_build=$("$OMG_NATIVE" --build --raw "tests/os-net/$osn_p.omg" "$OSN_W/$osn_p" 2>&1)
    assert_contains "and $osn_p, which makes its own system calls" "built:" "$osn_build"
done
for osn_p in umsg uicmp urights upackets unet uroute ulong ugroup ucalls uleave ushut uscript uready ucaps uopts ueffects uurgent udiag ucounts usettings uraw ustamps uports uways uframes ucard utun uchange uscope uwild uoutside uhear ufire; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/os-net/$osn_p.omg"; } > "$OSN_W/$osn_p.omg"
    osn_build=$("$OMG_NATIVE" --build --raw "$OSN_W/$osn_p.omg" "$OSN_W/$osn_p" 2>&1)
    assert_contains "and $osn_p too" "built:" "$osn_build"
done
# Two servers for https. /etc/ca.pem says that the first one can be trusted.
osn_tls=""
osn_ca="$OSN_W/motd=etc/no-ca"
osn_browser=()
if command -v openssl >/dev/null 2>&1; then
    osn_ca="$OSN_W/good.pem=etc/ca.pem"
    # Both serve the same page. Only a browser that ran its script will
    # find the address in the paragraph, including the port it spoke to.
    echo '<p>loading</p><script>document.querySelector("p").textContent=location.href</script>' > "$OSN_W/www/hello.html"
    osn_build=$("$OMG_NATIVE" --build tools/browser/browser.omg "$OSN_W/browser" 2>&1)
    assert_contains "the browser builds for the guest" "built:" "$osn_build"
    osn_browser=(--size 64 --add "$OSN_W/browser=bin/browser" --add tools/draw/fonts/Inter-Regular.ttf=usr/share/fonts/Inter-Regular.ttf)
    for osn_p in good bad; do
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 30 \
            -keyout "$OSN_W/$osn_p.key" -out "$OSN_W/$osn_p.pem" -subj "/CN=$osn_p" \
            -addext "subjectAltName=IP:10.0.2.2" >/dev/null 2>&1
        for osn_try in 1 2 3 4 5; do
            osn_https_port=$((20000 + RANDOM % 12000))
            (cd "$OSN_W/www" && exec openssl s_server -accept "$osn_https_port" -WWW -quiet \
                -cert "$OSN_W/$osn_p.pem" -key "$OSN_W/$osn_p.key") >/dev/null 2>&1 &
            osn_pid=$!
            sleep 0.3
            kill -0 "$osn_pid" 2>/dev/null && break
        done
        osn_tls="$osn_tls $osn_pid"
        eval "osn_https_$osn_p=$osn_https_port"
    done
fi
osn_build=$("$OMG_NATIVE" --build tools/unix/firewall.omg "$OSN_W/firewall-command" 2>&1)
assert_contains "the command firewall builds" "built:" "$osn_build"
osn_build=$("$OSN_W/build_os" "${osn_browser[@]}" --add "$osn_ca" --add "$OSN_W/firewall-command=bin/firewall" --add tools/desktop/usr/lib/firewall=usr/lib/firewall \
    --add "$OSN_W/http_server=bin/http_server" --add "$OSN_W/usock=bin/usock" \
    --add "$OSN_W/usys=bin/usys" --add "$OSN_W/umsg=bin/umsg" --add "$OSN_W/uicmp=bin/uicmp" --add "$OSN_W/urights=bin/urights" --add "$OSN_W/upackets=bin/upackets" --add "$OSN_W/unet=bin/unet" --add "$OSN_W/uroute=bin/uroute" --add "$OSN_W/ulong=bin/ulong" --add "$OSN_W/ugroup=bin/ugroup" --add "$OSN_W/ucalls=bin/ucalls" --add "$OSN_W/uleave=bin/uleave" --add "$OSN_W/ushut=bin/ushut" --add "$OSN_W/uscript=bin/uscript" --add "$OSN_W/uready=bin/uready" --add "$OSN_W/ucaps=bin/ucaps" --add "$OSN_W/uopts=bin/uopts" --add "$OSN_W/ueffects=bin/ueffects" --add "$OSN_W/uurgent=bin/uurgent" --add "$OSN_W/udiag=bin/udiag" --add "$OSN_W/ucounts=bin/ucounts" --add "$OSN_W/usettings=bin/usettings" --add "$OSN_W/uraw=bin/uraw" --add "$OSN_W/ustamps=bin/ustamps" --add "$OSN_W/uports=bin/uports" --add "$OSN_W/uways=bin/uways" --add "$OSN_W/uframes=bin/uframes" --add "$OSN_W/ucard=bin/ucard" --add "$OSN_W/utun=bin/utun" --add "$OSN_W/uchange=bin/uchange" --add "$OSN_W/uscope=bin/uscope" --add "$OSN_W/uwild=bin/uwild" --add "$OSN_W/uoutside=bin/uoutside" --add "$OSN_W/uhear=bin/uhear" --add "$OSN_W/udns=bin/udns" --add "$OSN_W/motd=etc/motd" \
    --add "$OSN_W/network=etc/network" \
    --add "$OSN_W/www/page.txt=www/page.txt" --add "$OSN_W/www/big.bin=www/big.bin" "$OSN_W/programs-disk" 2>&1)
assert_contains "a disk image with programs builds" "OMG-OS Image Build Complete" "$osn_build"
osn_build=$("$OSN_W/build_os" --add "$OSN_W/usock=bin/usock" --add "$OSN_W/fixed=etc/network" "$OSN_W/fixed-disk" 2>&1)
assert_contains "and one with an address in /etc/network" "OMG-OS Image Build Complete" "$osn_build"
for osn_p in tools/wifi/wifi.omg:omg-wifi tools/shell/shell.omg:sh tools/unix/mkdir.omg:mkdir tools/unix/sleep.omg:sleep tools/unix/grep.omg:grep tests/os-net/flood.omg:flood tests/fixtures/os/usb_wifi.omg:usb_wifi tests/wifi/point.omg:wifi-point \
    tools/bluetooth/bluetooth.omg:omg-bluetooth tests/fixtures/os/usb_bluetooth.omg:usb_bluetooth \
    tools/desktop/sound/soundd.omg:soundd tools/desktop/sound/volume.omg:volume tests/bluetooth/tone.omg:tone; do
    osn_build=$("$OMG_NATIVE" --build "${osn_p%:*}" "$OSN_W/${osn_p#*:}" 2>&1)
    assert_contains "${osn_p%:*} builds" "built:" "$osn_build"
done
for osn_p in tools/wifi/raw/tap.omg:omg-tap tools/usb/raw/talk.omg:omg-usb-talk; do
    osn_build=$("$OMG_NATIVE" --build --raw "${osn_p%:*}" "$OSN_W/${osn_p#*:}" 2>&1)
    assert_contains "${osn_p%:*} builds" "built:" "$osn_build"
done
osn_build=$("$OSN_W/build_os" --size 64 --add "$OSN_W/sh=bin/sh" --add "$OSN_W/mkdir=bin/mkdir" --add "$OSN_W/sleep=bin/sleep" --add "$OSN_W/grep=bin/grep" --add "$OSN_W/omg-wifi=bin/omg-wifi" --add "$OSN_W/omg-tap=bin/omg-tap" --add "$OSN_W/omg-usb-talk=bin/omg-usb-talk" --add "$OSN_W/flood=bin/flood" \
    --add tools/wifi/firmware=usr/lib/firmware --add tests/os-net/wifi.sh=check/wifi.sh "$OSN_W/wifi-disk" 2>&1)
assert_contains "and one for Wi-Fi" "OMG-OS Image Build Complete" "$osn_build"
osn_build=$("$OSN_W/build_os" --size 32 --add "$OSN_W/sh=bin/sh" --add "$OSN_W/mkdir=bin/mkdir" --add "$OSN_W/sleep=bin/sleep" --add "$OSN_W/grep=bin/grep" --add "$OSN_W/omg-bluetooth=bin/omg-bluetooth" --add "$OSN_W/omg-usb-talk=bin/omg-usb-talk" \
    --add tools/bluetooth/firmware=usr/lib/firmware/intel --add tests/os-net/bluetooth.sh=check/bluetooth.sh \
    --add "$OSN_W/soundd=bin/soundd" --add "$OSN_W/volume=bin/volume" --add "$OSN_W/tone=bin/tone" --add tests/os-net/headphones.sh=check/headphones.sh "$OSN_W/bluetooth-disk" 2>&1)
assert_contains "and one for Bluetooth" "OMG-OS Image Build Complete" "$osn_build"

# osn_address: the machine for tests/os-net/peer_addr.omg, which says when it
# is time to type something.
osn_address() {
    local run="$OSN_W/peer_addr-e1000" port peer qemu
    trap '' PIPE
    timeout $((OSN_TIMEOUT * 4)) "$OSN_W/peer_addr" "$run" > "$run.out" 2>&1 &
    peer=$!
    osn_wait "$run.out" '^port '
    port=$(sed -n 's/^port //p' "$run.out" | tr -d '\r')
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/fixed-disk.img" \
        -serial "file:$run.log" -monitor stdio \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -netdev "socket,id=n0,connect=127.0.0.1:$port" -device e1000,netdev=n0 \
        < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_wait "$run.out" '^now taken\|^done'
    osn_type "usock show /proc/net/status"
    osn_wait "$run.log" '^\[TERM\] rival '
    osn_wait "$run.log" '^\[NET\] address 2001:'
    osn_type "ping 2001:db8:7::60 1"
    osn_wait "$run.log" '^\[TERM\] 1 sent, 1 answered'
    touch "$run.taken"
    osn_wait "$run.out" '^now gateway\|^done'
    osn_type "net 192.168.7.60/24 192.168.7.2 9.9.9.9"
    osn_wait "$run.out" '^now dhcp\|^done'
    osn_type "net"
    osn_wait "$run.log" '^\[TERM\] Sent '
    osn_type "net dhcp"
    osn_wait "$run.out" '^now fixed\|^done'
    osn_type "usock show /proc/net/status"
    osn_wait "$run.log" '^\[TERM\] lease '
    osn_type "net 192.168.7.60/33"
    osn_wait "$run.log" '^\[TERM\] Usage: net '
    osn_type "net 192.168.7.60/24"
    wait "$peer"
    osn_type "net 2001:db8:7::61/64 fe80::3"
    osn_wait "$run.log" '^\[NET\] address 2001:db8:7::61/64'
    osn_type "usock show /proc/net/status"
    osn_times 3 "$run.log" '^\[TERM\] card '
    osn_times 3 "$run.log" '^\[TERM\] state '
    sleep 0.5
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_later osn_address

# osn_alone: a machine without a card. There only what a program does itself counts in the
# counters of the network.
osn_alone() {
    local run="$OSN_W/alone" qemu
    trap '' PIPE
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 256M -display none -snapshot -drive "format=raw,file=$OSN_W/programs-disk.img" \
        -serial "file:$run.log" -monitor stdio -nic none \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_type "ucounts"
    osn_wait "$run.log" '^\[TERM\] cnt done\|^\[TERM\] ucounts .* ended'
    osn_type "usettings"
    osn_wait "$run.log" '^\[TERM\] set done\|^\[TERM\] usettings .* ended'
    osn_type "uraw"
    osn_wait "$run.log" '^\[TERM\] raw done\|^\[TERM\] uraw .* ended'
    osn_type "ustamps"
    osn_wait "$run.log" '^\[TERM\] stamp done\|^\[TERM\] ustamps .* ended'
    osn_type "uports"
    osn_wait "$run.log" '^\[TERM\] port done\|^\[TERM\] uports .* ended'
    osn_type "uways"
    osn_wait "$run.log" '^\[TERM\] ways done\|^\[TERM\] uways .* ended'
    osn_type "uframes"
    osn_wait "$run.log" '^\[TERM\] frame done\|^\[TERM\] uframes .* ended'
    osn_type "ucard"
    osn_wait "$run.log" '^\[TERM\] card done\|^\[TERM\] ucard .* ended'
    osn_type "utun"
    osn_wait "$run.log" '^\[TERM\] tun done\|^\[TERM\] utun .* ended'
    osn_type "uchange"
    osn_wait "$run.log" '^\[TERM\] chg done\|^\[TERM\] uchange .* ended'
    # The rules of a new system turn away what comes in, and Linux has none.
    osn_type "firewall allow any"
    osn_wait "$run.log" '^\[NET\] firewall: 3 rules'
    osn_type "uscope"
    osn_wait "$run.log" '^\[TERM\] scope done\|^\[TERM\] uscope .* ended'
    osn_type "uwild 2"
    osn_wait "$run.log" '^\[TERM\] wild done\|^\[TERM\] uwild .* ended'
    osn_type "uoutside"
    osn_wait "$run.log" '^\[TERM\] out done\|^\[TERM\] uoutside .* ended'
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_later osn_alone

# osn_hear <card>: the program uhear wants to see what is for other machines, and
# tests/os-net/peer_hear.omg looks whether this card shows it.
osn_hear() {
    local run="$OSN_W/peer_hear-$1" port peer qemu
    trap '' PIPE
    timeout $((OSN_TIMEOUT * 4)) "$OSN_W/peer_hear" > "$run.out" 2>&1 &
    peer=$!
    osn_wait "$run.out" '^port '
    port=$(sed -n 's/^port //p' "$run.out" | tr -d '\r')
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 256M -display none -snapshot -drive "format=raw,file=$OSN_W/programs-disk.img" \
        -serial "file:$run.log" -monitor stdio \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -netdev "socket,id=n0,connect=127.0.0.1:$port" -device "$1,netdev=n0" \
        < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_type "uhear"
    wait "$peer"
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_later osn_hear e1000
osn_later osn_hear rtl8139
osn_later osn_hear virtio-net-pci

# osn_fire: a machine with a firewall. The program ufire on it does what peer_fire says.
"$OSN_W/peer_fire" rules > "$OSN_W/firewall"
osn_build=$("$OSN_W/build_os" --add "$OSN_W/ufire=bin/ufire" --add "$OSN_W/fixed=etc/network" \
    --add "$OSN_W/firewall=etc/firewall" "$OSN_W/fire-disk" 2>&1)
assert_contains "and one with rules in /etc/firewall" "OMG-OS Image Build Complete" "$osn_build"
osn_fire() {
    local run="$OSN_W/peer_fire-e1000" port peer qemu
    trap '' PIPE
    timeout $((OSN_TIMEOUT * 4)) "$OSN_W/peer_fire" > "$run.out" 2>&1 &
    peer=$!
    osn_wait "$run.out" '^port '
    port=$(sed -n 's/^port //p' "$run.out" | tr -d '\r')
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/fire-disk.img" \
        -serial "file:$run.log" -monitor stdio \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -netdev "socket,id=n0,connect=127.0.0.1:$port" -device e1000,netdev=n0 \
        < "$run.mon" > "$run.qemu" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_type "ufire"
    wait "$peer"
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_later osn_fire

# osn_names: two machines on one cable that find each other by their names (tools/names).
# The cable is QEMU's network, through a hub in the first one. On the second one the
# service runs until Ctrl+C is pressed.
osn_build=$("$OMG_NATIVE" --build tools/names/namesd.omg "$OSN_W/namesd" 2>&1)
assert_contains "the service that finds names builds" "built:" "$osn_build"
for osn_p in one two; do
    echo "$osn_p" > "$OSN_W/$osn_p"
    osn_build=$("$OSN_W/build_os" --add "$OSN_W/namesd=bin/namesd" --add "$OSN_W/usock=bin/usock" --add "$OSN_W/$osn_p=etc/hostname" \
        --add tools/desktop/usr/lib/firewall=usr/lib/firewall "$OSN_W/names-$osn_p" 2>&1)
    assert_contains "and a disk for the computer $osn_p" "OMG-OS Image Build Complete" "$osn_build"
done
osn_names() {
    local run="$OSN_W/names" name qemu cable
    local -a net
    trap '' PIPE
    cable=$((12000 + ($$ * 17 + RANDOM) % 7000))
    for name in one two; do
        mkfifo "$run-$name.mon"
        if [ "$name" = one ]; then
            net=(-netdev user,id=n0 -netdev hubport,hubid=1,id=h0,netdev=n0
                -netdev "socket,id=n1,listen=127.0.0.1:$cable" -netdev hubport,hubid=1,id=h1,netdev=n1
                -netdev hubport,hubid=1,id=h2 -device e1000e,netdev=h2,mac=52:54:00:00:00:01)
        else
            net=(-netdev "socket,id=n0,connect=127.0.0.1:$cable" -device virtio-net-pci,netdev=n0,mac=52:54:00:00:00:02)
        fi
        "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/names-$name.img" \
            -serial "file:$run-$name.log" -monitor stdio \
            -fw_cfg "name=opt/omgos/cmdline,string=console=serial" "${net[@]}" \
            < "$run-$name.mon" > "$run-$name.qemu" 2>&1 &
        qemu="${qemu:-} $!"
        [ "$name" = one ] && exec 7> "$run-one.mon" || exec 9> "$run-two.mon"
        osn_wait "$run-$name.log" '^\[OMG-OS\] Console ready'
        osn_wait "$run-$name.log" '^\[NET\] address 10\.'
    done
    exec 8>&7
    osn_type "namesd &"
    osn_wait "$run-one.log" '^\[TERM\] this computer is one.local'
    exec 8>&9
    osn_type "namesd"
    osn_wait "$run-two.log" '^\[TERM\] this computer is two.local'
    exec 8>&7
    osn_type "ping two.local 1"
    osn_wait "$run-one.log" '^\[TERM\] 1 sent, '
    osn_type "usock find two.local"
    osn_wait "$run-one.log" '^\[TERM\] found '
    osn_type "namesd find two.local a"
    osn_wait "$run-one.log" '^\[TERM\] two.local  \|^\[TERM\] namesd: '
    osn_type "usock show /etc/resolv.conf"
    osn_wait "$run-one.log" '^\[TERM\] nameserver '
    exec 8>&9
    osn_type "^"
    sleep 2                             # it says goodbye first
    osn_type "usock show /etc/resolv.conf"
    osn_wait "$run-two.log" '^\[TERM\] nameserver '
    exec 8>&7
    osn_type "host two.local"
    osn_wait "$run-one.log" '^\[TERM\] two.local: no such name'
    echo quit >&7 2>/dev/null
    echo quit >&9 2>/dev/null
    exec 7>&- 8>&- 9>&-
    # shellcheck disable=SC2086
    wait $qemu
}
osn_later osn_names
osn_begin

# osn_clock: a machine whose clock is a day slow. Somebody sets it, and still wrong. Then
# the time service starts, with three time servers on this computer, of which one is wrong
# too. Leaves its log in clock.log.
for osn_p in tools/timed/timed tests/timed/server tools/unix/date; do
    osn_build=$("$OMG_NATIVE" --build "$osn_p.omg" "$OSN_W/$(basename "$osn_p")" 2>&1)
    assert_contains "$osn_p builds" "built:" "$osn_build"
done
osn_times=""
for osn_p in 0 0 90000; do
    "$OSN_W/server" "$osn_p" > "$OSN_W/time.out" 2>&1 &
    osn_timers="${osn_timers:-} $!"
    osn_wait "$OSN_W/time.out" '^port '
    osn_time_port=$(sed -n 's/^port //p' "$OSN_W/time.out")
    osn_times="$osn_times, \"10.0.2.2:$osn_time_port\""
    if [ "$osn_p" = 90000 ]; then osn_wrong_server="10.0.2.2:$osn_time_port"; fi
    mv "$OSN_W/time.out" "$OSN_W/time.$osn_time_port"
done
echo "servers = [${osn_times#, }]" > "$OSN_W/time.toml"
osn_build=$("$OSN_W/build_os" --add "$OSN_W/timed=bin/timed" --add "$OSN_W/date=bin/setdate" --add "$OSN_W/time.toml=etc/time.toml" "$OSN_W/clock-disk" 2>&1)
assert_contains "and an image with the time service" "OMG-OS Image Build Complete" "$osn_build"
osn_clock() {
    local run="$OSN_W/clock" qemu
    trap '' PIPE
    mkfifo "$run.mon"
    "$OSN_QEMU" -m 128M -display none -snapshot -drive "format=raw,file=$OSN_W/clock-disk.img" \
        -serial "file:$run.log" -monitor stdio -rtc "base=$(date -u -d '-25 hours' +%Y-%m-%dT%H:%M:%S)" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -netdev user,id=n0 -device virtio-net-pci,netdev=n0 < "$run.mon" > "$run.out" 2>&1 &
    qemu=$!
    exec 8> "$run.mon"
    osn_wait "$run.log" '^\[OMG-OS\] Console ready'
    osn_wait "$run.log" '^\[NET\] address 10.0.2.15'
    osn_type "setdate -s 2037-02-03"
    osn_wait "$run.log" '^\[TERM\] Tue Feb'
    osn_type "date"
    osn_wait "$run.log" '^\[TERM\] 20..-..-.. ..:..:..'
    osn_type "timed &"
    osn_wait "$run.log" '^\[TERM\] the clock is right, says'
    osn_type "timed status"
    osn_wait "$run.log" '^\[TERM\] 10.0.2.2:.*not used'
    osn_type "date"
    osn_times 2 "$run.log" '^\[TERM\] 20..-..-.. ..:..:..'
    date -u +%s > "$run.now"
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$qemu"
}
osn_clock &
osn_jobs="$osn_jobs $!"

# osn_programs: the machine that runs them. Leaves its log in programs.log, and
# what this computer was given by its web server in programs.host.
osn_programs() {
    local log="$OSN_W/programs.log" host="$OSN_W/programs.host" port try pid w n=0
    trap '' PIPE
    mkfifo "$OSN_W/programs.mon"
    for try in 1 2 3 4 5; do
        port=$((20000 + RANDOM % 12000))
        : > "$log"
        "$OSN_QEMU" -m 256M -smp 4 -display none -snapshot -drive "format=raw,file=$OSN_W/programs-disk.img" \
            -serial "file:$log" -monitor stdio \
            -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
            -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$port-:8080" -device e1000e,netdev=n0 \
            < "$OSN_W/programs.mon" > "$OSN_W/programs.out" 2>&1 &
        pid=$!
        exec 8> "$OSN_W/programs.mon"
        sleep 0.5
        kill -0 "$pid" 2>/dev/null && break
    done
    osn_wait "$log" '^\[OMG-OS\] Console ready'
    osn_wait "$log" '^\[NET\] address '
    osn_type "usys"
    osn_wait "$log" '^\[TERM\] sys done\|^\[TERM\] usys .* ended'
    osn_type "usys 6"
    osn_times 2 "$log" '^\[TERM\] sys done\|^\[TERM\] usys .* ended'
    osn_type "umsg"
    osn_wait "$log" '^\[TERM\] msg done\|^\[TERM\] umsg .* ended'
    osn_type "umsg 6"
    osn_times 2 "$log" '^\[TERM\] msg done\|^\[TERM\] umsg .* ended'
    osn_type "uicmp"
    osn_wait "$log" '^\[TERM\] icmp done\|^\[TERM\] uicmp .* ended'
    osn_type "uicmp 6"
    osn_times 2 "$log" '^\[TERM\] icmp done\|^\[TERM\] uicmp .* ended'
    osn_type "urights"
    osn_wait "$log" '^\[TERM\] fd done\|^\[TERM\] urights .* ended'
    osn_type "upackets"
    osn_wait "$log" '^\[TERM\] pk done\|^\[TERM\] upackets .* ended'
    osn_type "unet"
    osn_wait "$log" '^\[TERM\] net done\|^\[TERM\] unet .* ended'
    osn_type "uroute"
    osn_wait "$log" '^\[TERM\] route done\|^\[TERM\] uroute .* ended'
    osn_type "ulong"
    osn_wait "$log" '^\[TERM\] long is done\|^\[TERM\] ulong .* ended'
    osn_type "ugroup"
    osn_wait "$log" '^\[TERM\] group done\|^\[TERM\] ugroup .* ended'
    osn_type "ucalls"
    osn_wait "$log" '^\[TERM\] calls done\|^\[TERM\] ucalls .* ended'
    osn_type "uleave"
    osn_wait "$log" '^\[TERM\] leave done\|^\[TERM\] uleave .* ended'
    osn_type "ushut"
    osn_wait "$log" '^\[TERM\] shut done\|^\[TERM\] ushut .* ended'
    osn_type "uscript"
    osn_wait "$log" '^\[TERM\] script done\|^\[TERM\] uscript .* ended'
    osn_type "uready"
    osn_wait "$log" '^\[TERM\] ready done\|^\[TERM\] uready .* ended'
    osn_type "ucaps"
    osn_wait "$log" '^\[TERM\] caps done\|^\[TERM\] ucaps .* ended'
    osn_type "uopts"
    osn_wait "$log" '^\[TERM\] opts done\|^\[TERM\] uopts .* ended'
    osn_type "ueffects"
    osn_wait "$log" '^\[TERM\] does done\|^\[TERM\] ueffects .* ended'
    osn_type "uurgent"
    osn_wait "$log" '^\[TERM\] oob done\|^\[TERM\] uurgent .* ended'
    osn_type "udiag"
    osn_wait "$log" '^\[TERM\] diag done\|^\[TERM\] udiag .* ended'
    osn_type "usock dns"
    osn_wait "$log" '^\[TERM\] nameserver '
    osn_type "usock refused"
    osn_wait "$log" '^\[TERM\] refused ok\|^\[TERM\] usock .* ended'
    osn_type "usock dns 127.0.0.1"
    osn_wait "$log" '^\[TERM\] dns is'
    osn_type "udns &"
    osn_wait "$log" '^\[TERM\] udns '
    osn_type "usock get web.test $osn_http_port /page.txt"
    osn_wait "$log" '^\[TERM\] got status\|^\[TERM\] usock .* ended'
    for w in accept read write poll; do
        n=$((n + 1))
        osn_type "usock wait $w"
        osn_wait "$log" "^\[TERM\] waiting in $w"
        sleep 0.3
        osn_type "^"
        osn_times $n "$log" '^\[TERM\] usock .* ended, exit code 130'
    done
    # The rules of a new system let nobody in, until somebody changes them.
    osn_type "http_server /www 8080 --quiet --host 0.0.0.0"
    osn_wait "$log" '^\[TERM\] serving files'
    sleep 0.5
    timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /page.txt > "$host.refused" 2>&1
    osn_type "^"
    osn_wait "$log" '^\[TERM\] stopped$'
    osn_type "firewall allow tcp 8080 from 10.0.2.0/24"
    osn_wait "$log" '^\[NET\] firewall: 4 rules'
    osn_type "firewall"
    osn_wait "$log" '^\[TERM\] Turned away:'
    osn_type "http_server /www 8080 --quiet --host 0.0.0.0"
    osn_times 2 "$log" '^\[TERM\] serving files'
    sleep 0.5
    {
        timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /page.txt
        timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /big.bin
        timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /missing
        timeout 20 "$OSN_W/usock" many 127.0.0.1 "$port" /page.txt 4
    } > "$host" 2>&1
    osn_type "^"
    osn_times 2 "$log" '^\[TERM\] stopped$'
    # Without --host it is for this machine only.
    osn_type "http_server /www 8080 --quiet &"
    osn_times 3 "$log" '^\[TERM\] serving files'
    sleep 0.5
    timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /page.txt > "$host.closed" 2>&1
    for w in 1 2 3 4; do
        osn_type "usock leave 25"
        osn_times $w "$log" '^\[TERM\] leaving 25 open'
    done
    osn_type "usock many 127.0.0.1 8080 /page.txt 50"
    osn_wait "$log" '^\[TERM\] [0-9]* of 50 got\|^\[TERM\] ValueError'
    if [ -n "$osn_tls" ]; then
        osn_type "fetch https://10.0.2.2:$osn_https_good/page.txt tls.txt"
        osn_wait "$log" '^\[TERM\] Saved as tls.txt\|^\[TERM\] fetch'
        osn_type "ls"
        osn_wait "$log" '^\[TERM\] .* files, '
        osn_type "fetch https://10.0.2.2:$osn_https_bad/page.txt"
        osn_wait "$log" '^\[TERM\] fetch .* ended, exit code 1'
        # Run in the background so the console reports each exit, even
        # when the result is a page explaining why it could not load.
        n=0
        for port in "$osn_https_good" "$osn_https_bad"; do
            osn_type "browser --dump --ca-file /etc/ca.pem https://10.0.2.2:$port/hello.html &"
            n=$((n + 1))
            osn_times "$n" "$log" '^\[TERM\] browser (pid [0-9]*) ended, exit code [0-9]' || break
        done
    fi
    echo quit >&8 2>/dev/null
    exec 8>&-
    wait "$pid"
}
osn_programs &
osn_programs_pid=$!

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

osn_wait "$OSN_LOG" '^\[OMG-OS\] Console ready'
osn_wait "$OSN_LOG" '^\[NET\] address 10.0.2.15 mask 255.255.255.0 gateway 10.0.2.2 dns 10.0.2.3 lease 86400 s'
assert_eq "gets its address, gateway and DNS server by DHCP" "0" "$?"
osn_type "ping 10.0.2.2 3"
osn_wait "$OSN_LOG" '^\[TERM\] 3 sent, 3 answered'
assert_eq "ping, typed in the terminal, reaches the gateway" "0" "$?"
osn_type "net"
osn_wait "$OSN_LOG" '^\[TERM\] Address 10.0.2.15 mask'
assert_eq "net shows the address" "0" "$?"
osn_type "sockets"
osn_wait "$OSN_LOG" '^\[TERM\] udp \*:68  '
assert_eq "sockets shows the one that DHCP uses" "0" "$?"
osn_type "host 10.0.2.2"
osn_wait "$OSN_LOG" '^\[TERM\] 10.0.2.2 has address 10.0.2.2'
assert_eq "host answers for an address" "0" "$?"
osn_type "fetch http://10.0.2.2:$osn_http_port/page.txt page.txt"
osn_wait "$OSN_LOG" '^\[TERM\] Status 200, 50020 bytes in '
assert_eq "fetch gets a page from a web server" "0" "$?"
osn_wait "$OSN_LOG" '^\[TERM\] Saved as page.txt'
osn_type "cat page.txt"
osn_wait "$OSN_LOG" '^\[TERM\] Hello from the host'
assert_eq "and saves it" "0" "$?"
osn_type "fetch 10.0.2.2:$osn_http_port/missing"
osn_wait "$OSN_LOG" '^\[TERM\] Status 404'
assert_eq "fetch tells when there is no such page" "0" "$?"
echo quit >&8 2>/dev/null
exec 8>&-
wait "$osn_pid"
trap - PIPE

section "OMG-OS: programs on the network"
wait "$osn_programs_pid"
OSN_LOG="$OSN_W/programs.log"
osn_said() { grep -c -- "^\[TERM\] $1" "$OSN_LOG"; }

# The same executable, here and there. Not every Linux has IPv6: what one that has
# it says (6.8) is in usys6.expected, and must be true here as well if it can be.
(timeout 20 "$OSN_W/usys" > "$OSN_W/usys.linux" 2>&1)
assert_eq "every system call for sockets gives what it gives on Linux" "$(cat "$OSN_W/usys.linux")" \
    "$(sed -n 's/^\[TERM\] sys /sys /p' "$OSN_LOG" | tr -d '\r' | sed '/^sys done/q')"
osn_six=$(cat tests/os-net/usys6.expected)
assert_eq "and with IPv6" "$osn_six" \
    "$(sed -n 's/^\[TERM\] sys /sys /p' "$OSN_LOG" | tr -d '\r' | sed '1,/^sys done/d')"
if grep -q '^0*1 .* lo$' /proc/net/if_inet6 2>/dev/null; then
    assert_eq "which is what this computer says too" "$osn_six" "$(timeout 20 "$OSN_W/usys" 6 2>&1)"
fi
assert_eq "messages, time limits and options of sockets are as on Linux" "$(cat tests/os-net/umsg.expected)" \
    "$(sed -n 's/^\[TERM\] msg /msg /p' "$OSN_LOG" | tr -d '\r' | sed '/^msg done/q')"
assert_eq "and with IPv6" "$(cat tests/os-net/umsg6.expected)" \
    "$(sed -n 's/^\[TERM\] msg /msg /p' "$OSN_LOG" | tr -d '\r' | sed '1,/^msg done/d')"
assert_eq "so are echo requests, raw sockets and what is told about lost packets" "$(cat tests/os-net/uicmp.expected)" \
    "$(sed -n 's/^\[TERM\] icmp /icmp /p' "$OSN_LOG" | tr -d '\r' | sed '/^icmp done/q')"
assert_eq "and with IPv6" "$(cat tests/os-net/uicmp6.expected)" \
    "$(sed -n 's/^\[TERM\] icmp /icmp /p' "$OSN_LOG" | tr -d '\r' | sed '1,/^icmp done/d')"
assert_eq "and what programs hand each other through local sockets" "$(cat tests/os-net/urights.expected)" \
    "$(sed -n 's/^\[TERM\] fd /fd /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "and the local sockets that keep messages apart" "$(cat tests/os-net/upackets.expected)" \
    "$(sed -n 's/^\[TERM\] pk /pk /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "cards, addresses, routes and open sockets are told as on Linux" "$(cat tests/os-net/unet.expected)" \
    "$(sed -n 's/^\[TERM\] net /net /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "and to programs that ask through a netlink socket" "$(cat tests/os-net/uroute.expected)" \
    "$(sed -n 's/^\[TERM\] route /route /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "datagrams longer than a packet on the line are sent, split or refused as on Linux" "$(cat tests/os-net/ulong.expected)" \
    "$(sed -n 's/^\[TERM\] long /long /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "datagrams to groups and to everybody reach whom they reach on Linux, and sockets share a port as there" "$(cat tests/os-net/ugroup.expected)" \
    "$(sed -n '/^\[TERM\] group /s/^\[TERM\] //p; s/^\[TERM\] \(\/proc\/net\/[a-z_0-9]*\)\r*$/\1/p' "$OSN_LOG" | tr -d '\r')"
assert_eq "calls wait, are refused and are taken as on Linux, and what is sent waits for more as there" "$(cat tests/os-net/ucalls.expected)" \
    "$(sed -n 's/^\[TERM\] calls /calls /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "a socket can forget the other side, and is as good as new after that, as on Linux" "$(cat tests/os-net/uleave.expected)" \
    "$(sed -n 's/^\[TERM\] leave /leave /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "a program that is shut in a directory does not get out of it, or as on Linux" "$(cat tests/os-net/ushut.expected)" \
    "$(sed -n 's/^\[TERM\] shut /shut /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "a file that begins with #! is run by the program it names, as on Linux" "$(cat tests/os-net/uscript.expected)" \
    "$(sed -n 's/^\[TERM\] script /script /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "epoll tells of what is ready in the order and as often as on Linux" "$(cat tests/os-net/uready.expected)" \
    "$(sed -n 's/^\[TERM\] ready /ready /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "single rights of root are given up, kept and passed on as on Linux, and each is good for the same" "$(cat tests/os-net/ucaps.expected)" \
    "$(sed -n 's/^\[TERM\] caps /caps /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "every option of every kind of socket takes and gives the values that it does on Linux" "$(cat tests/os-net/uopts.expected)" \
    "$(sed -n 's/^\[TERM\] opts /opts /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "and does what it does there" "$(cat tests/os-net/ueffects.expected)" \
    "$(sed -n 's/^\[TERM\] does /does /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "urgent data of TCP stands out from the rest as on Linux" "$(cat tests/os-net/uurgent.expected)" \
    "$(sed -n 's/^\[TERM\] oob /oob /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "lists of sockets, what is known about each, and ending them (ss) are as on Linux" "$(cat tests/os-net/udiag.expected)" \
    "$(sed -n 's/^\[TERM\] diag /diag /p' "$OSN_LOG" | tr -d '\r')"
assert_eq "/etc/resolv.conf names the DNS server that /etc/network says" "1" "$(osn_said 'nameserver 10.0.2.4')"
assert_eq "what goes wrong raises an error" "5 1" "$(osn_said 'raises: ') $(osn_said 'refused ok')"
osn_page=$("$OSN_W/usock" get 127.0.0.1 "$osn_http_port" /page.txt)
assert_contains "this computer's web server gives out the page" "got status 200, 50020 bytes" "$osn_page"
assert_eq "a program looks up a name and fetches the page there" "$osn_page" \
    "$(grep '^\[TERM\] got ' "$OSN_LOG" | sed 's/^\[TERM\] //' | tr -d '\r')"
assert_eq "one that waits in accept, read, write or poll can be stopped" "4" "$(osn_said 'usock .* ended, exit code 130')"
assert_eq "OMG's web server serves pages from OMG-OS" \
    "$osn_page
$("$OSN_W/usock" get 127.0.0.1 "$osn_http_port" /big.bin)
$("$OSN_W/usock" get 127.0.0.1 "$osn_http_port" /missing)
4 of 4 $osn_page" "$(cat "$OSN_W/programs.host")"
assert_eq "and stops by itself when Ctrl+C is pressed" "2" "$(osn_said 'stopped')"
assert_eq "the rules of a new system let nobody call it" "0" "$(grep -c '^got status 200' "$OSN_W/programs.host.refused")"
assert_eq "firewall says who may call, and who was turned away" "  1  in allow tcp 8080 from 10.0.2.0/24
  2  in allow ping from network
  3  in allow udp 5353 from network
  4  in refuse                           once
What no rule is about is allowed.
Turned away:
  tcp 8080 from 10.0.2.2, once, N s ago" \
    "$(tr -d '\r' < "$OSN_LOG" | sed -n '/\$ firewall$/,/ ago$/s/^\[TERM\] //p' | sed '1d;/^$/d;s/, [0-9]* s ago/, N s ago/')"
assert_eq "without --host it does not answer other computers" "0" "$(grep -c '^got status 200' "$OSN_W/programs.host.closed")"
assert_eq "connections that programs leave open are closed" "4" "$(osn_said 'leaving 25 open')"
assert_eq "it serves fifty at once" "50 of 50 $osn_page" \
    "$(sed -n 's/^\[TERM\] \([0-9]* of 50 got\)/\1/p' "$OSN_LOG" | tr -d '\r')"
if [ -n "$osn_tls" ]; then
    assert_eq "fetch gets a page over https, on a machine without RDRAND" "1 1" \
        "$(osn_said 'Status 200, 50020 bytes in ') $(osn_said ' *tls.txt  *50020 B')"
    assert_eq "but not from a server that nobody vouches for" "1" \
        "$(osn_said 'fetch: the secure connection to 10.0.2.2 failed: its certificate')"
    assert_eq "both browsers finish on OMG OS" "2" "$(osn_said 'browser (pid [0-9]*) ended, exit code 0')"
    # Leave out the typed URL and fetch's earlier error. Join the lines
    # the console wrapped, separately for each invocation.
    osn_dump() {
        sed -n "/browser --dump .*:$1\\/hello\\.html &/,/browser (pid .* ended/{
            /browser --dump /d
            s/^\\[TERM\\] //p
        }" "$OSN_LOG" | tr -d '\r\n'
    }
    osn_loaded=$(osn_dump "$osn_https_good")
    osn_refused=$(osn_dump "$osn_https_bad")
    assert_eq "only the trusted HTTPS page runs its script in the browser" \
        "<p>https://10.0.2.2:$osn_https_good/hello.html</p>" "$(grep -o '<p>https://[^<]*</p>' <<< "$osn_loaded$osn_refused")"
    assert_contains "the error page names the refused URL" ">https://10.0.2.2:$osn_https_bad/hello.html</p>" "$osn_refused"
    # The terminal drops trailing spaces, even where it wraps a line.
    osn_why="its certificate was issued by bad,"
    assert_contains "the browser refuses the other server for its certificate" "${osn_why// /}" "${osn_refused// /}"
    # shellcheck disable=SC2086
    kill $osn_tls 2>/dev/null
else
    echo "  (no openssl here: https is not tested)"
fi
assert_eq "no program failed, and nothing panicked" "" \
    "$(grep '^\[TERM\] FAIL\|^\[TERM\] Traceback\|^\[FAULT\] .* in task [^d]\|^\[PANIC\]\|BUG:' "$OSN_LOG" | tr -d '\r')"
kill "$osn_http" 2>/dev/null
wait "$osn_http" 2>/dev/null

wait $osn_jobs

section "OMG-OS: ARP, IP, ICMP, UDP and DHCP against a hostile network"
osn_report peer_ip e1000

section "OMG-OS: the time from the network"
kill $osn_timers 2>/dev/null
osn_clock_says() { tr -d '\r' < "$OSN_W/clock.log" | sed -n 's/^\[TERM\] //p' | grep -- "$1"; }
assert_eq "date -s sets the clock" "2037-02-03 00:00" "$(osn_clock_says '^20..-..-.. ..:..:..$' | sed -n '1s/:..$//p')"
assert_eq "the time service sets it right" "the clock was N days fast, set it" "$(osn_clock_says '^the clock was' | sed 's/[0-9][0-9]*/N/')"
assert_contains "and it is right then" "The clock is right, to within" "$(osn_clock_says '^The clock is right')"
# Identify the outlier by its address. On a busy host the offset can round
# to -90.1 s. Use the same two seconds of leeway as for the clock below.
assert_eq "only the server with the wrong time is not believed" "$osn_wrong_server" \
    "$(osn_clock_says 'not used$' | awk '{print $1}')"
assert_eq "its clock is about 90 seconds fast" "yes" \
    "$(osn_clock_says 'not used$' | awk '$4 == "s" && $3 >= -92 && $3 <= -88 {print "yes"}')"
osn_clock_off=$(($(date -u -d "$(osn_clock_says '^20..-..-.. ..:..:..$' | sed -n 2p)" +%s) - $(cat "$OSN_W/clock.now")))
assert_eq "date says what it is on this computer" "yes" "$([ "${osn_clock_off#-}" -le 2 ] && echo yes || echo "$osn_clock_off s off")"
assert_eq "no task was stopped and nothing panicked" "" \
    "$(grep '^\[FAULT\] .* in task \|^\[PANIC\]\|BUG:' "$OSN_W/clock.log" | tr -d '\r')"

section "OMG-OS: an address set by hand, and one that somebody else has"
osn_report peer_addr e1000
OSN_LOG="$OSN_W/peer_addr-e1000.log"
# osn_status <n>: what /proc/net/status said the n-th time.
osn_status() {
    sed -n 's/^\[TERM\] //p' "$OSN_LOG" | tr -d '\r' \
        | awk -v n="$1" '/^card /{i++} i == n && /^(card|mac|link|from|state|address6?|gateway6?|dns6?|time|lease|rival|error) /' \
        | sed 's/ checking$//'
}
assert_eq "/proc/net/status says who has the address" "card Intel 82540EM
mac 52:54:00:12:34:56
link up
from file
state taken
address6 2001:db8:7::60/64
address6 fe80::5054:ff:fe12:3456/64
gateway6 fe80::1
dns6 2001:db8::53
rival 02:06:06:06:06:06" "$(osn_status 1)"
assert_eq "net shows an address set by hand, and who uses it too" "1 1 1" \
    "$(osn_said 'Address 192.168.7.60 mask 255.255.255.0 gateway 192.168.7.2') $(osn_said 'DNS 9.9.9.9, set in /etc/network') $(osn_said '02:06:06:06:06:06 uses our address too')"
assert_eq "and what the file says about IPv6, which the command has left alone" "1 1 1" \
    "$(osn_said 'Address 2001:db8:7::60/64, set in /etc/network') $(osn_said 'Router fe80::1') $(osn_said 'DNS 2001:db8::53')"
assert_eq "and does not take one that cannot be right" "1" "$(osn_said 'Usage: net ')"
assert_eq "and which time servers came with one from DHCP" "time 192.168.7.1
time 192.168.7.2" "$(osn_status 2 | grep '^time ')"
assert_eq "/proc/net/status says which address is used" "card Intel 82540EM
mac 52:54:00:12:34:56
link up
from file
state ok
address 192.168.7.60/24
address6 2001:db8:7::61/64
address6 fe80::5054:ff:fe12:3456/64
gateway6 fe80::3" "$(osn_status 3)"

section "OMG-OS: a firewall, who gets past it, and groups of machines"
osn_report peer_fire e1000

section "OMG-OS: TCP against a clumsy and a hostile machine"
osn_report peer_tcp e1000e

section "OMG-OS: IPv6, its routers and neighbours, against a hostile network"
osn_report peer_ip6 e1000e

section "OMG-OS: packets in pieces, against a hostile network"
osn_report peer_frag e1000e

section "OMG-OS: TCP over IPv6"
osn_report peer_tcp e1000

section "OMG-OS: ARP, IP, ICMP, UDP and DHCP with a virtio card"
osn_report peer_ip virtio-net-pci,disable-legacy=on

section "OMG-OS: TCP with a virtio card of the older kind"
osn_report peer_tcp virtio-net-pci,disable-modern=on

section "OMG-OS: ARP, IP, ICMP, UDP and DHCP with a card of Realtek"
osn_report peer_ip rtl8139

section "OMG-OS: TCP with an Intel card for servers"
osn_report peer_tcp igb

section "OMG-OS: the network after a sleep of the computer"
osn_report peer_rest e1000e
osn_report peer_rest usb:ncm

section "OMG-OS: network adapters on USB, against the same hostile networks"
osn_report peer_ip usb-net
osn_report peer_tcp usb:ncm
osn_report peer_frag usb:maker
osn_report peer_ip usb:bad
assert_eq "and an adapter finds nothing wrong with what it gets" "" \
    "$(cat "$OSN_W"/*.usb | grep '^FAIL')"
assert_eq "of two configurations it takes the one that follows the standard" "configuration 2" \
    "$(grep '^configuration' "$OSN_W/peer_frag-usb-maker.usb" | tr -d '\r')"

section "OMG-OS: a machine without a network"
assert_eq "what a program does counts in the same counters as on Linux (/proc/net/snmp, netstat, snmp6, sockstat)" \
    "$(cat tests/os-net/ucounts.expected)" "$(sed -n 's/^\[TERM\] cnt /cnt /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "the settings in /proc/sys/net say, take and do the same as on Linux" \
    "$(cat tests/os-net/usettings.expected)" "$(sed -n 's/^\[TERM\] set /set /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "raw sockets for every protocol, with headers of their own, do the same as on Linux" \
    "$(cat tests/os-net/uraw.expected)" "$(sed -n 's/^\[TERM\] raw /raw /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "TCP sends time stamps, and throws away what is older than them, as on Linux" \
    "$(cat tests/os-net/ustamps.expected)" "$(sed -n 's/^\[TERM\] stamp /stamp /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "ports are shared, and used again after the end of a connection, as on Linux" \
    "$(cat tests/os-net/uports.expected)" "$(sed -n 's/^\[TERM\] port /port /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "a program chooses how TCP finds its speed (cubic, reno, bbr), as on Linux" \
    "$(cat tests/os-net/uways.expected)" "$(sed -n 's/^\[TERM\] ways /ways /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "programs that listen to all frames, with filters and rings in memory, get the same as on Linux" \
    "$(cat tests/os-net/uframes.expected)" "$(sed -n 's/^\[TERM\] frame /frame /p' "$OSN_W/alone.log" | tr -d '\r')"

assert_eq "programs learn the same about a card as on Linux (ethtool, /sys/class/net)" \
    "$(cat tests/os-net/ucard.expected)" "$(sed -n 's/^\[TERM\] card /card /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "programs make cards of their own, and read and write their packets, as on Linux (/dev/net/tun)" \
    "$(cat tests/os-net/utun.expected)" "$(sed -n 's/^\[TERM\] tun /tun /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "programs change cards, addresses, routes, rules and neighbours, and hear of it, as on Linux" \
    "$(cat tests/os-net/uchange.expected)" "$(sed -n 's/^\[TERM\] chg /chg /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "addresses that every line has (fe80::) belong to one card, as on Linux" \
    "$(cat tests/os-net/uscope.expected)" "$(sed -n 's/^\[TERM\] scope /scope /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "a card that a program is can be the computer's connection" \
    "$(cat tests/os-net/uoutside.expected)" "$(sed -n 's/^\[TERM\] out /out /p' "$OSN_W/alone.log" | tr -d '\r')"
assert_eq "wild messages, calls and packets do no harm to the network" "wild speaks to itself 100 100" \
    "$(sed -n 's/^\[TERM\] wild speaks/wild speaks/p' "$OSN_W/alone.log" | tr -d '\r'; grep '^\[PANIC\]\|BUG:\|^\[FAULT\]' "$OSN_W/alone.log" | head -n 3)"
assert_eq "and what they have made gives its memory back" "wild round 1" \
    "$(sed -n 's/^\[TERM\] \(wild round 1\): .* than after the first \(.*\)$/\1 \2/p' "$OSN_W/alone.log" | tr -d '\r' | awk '$4 < 256 { print $1, $2, $3 }')"

section "OMG-OS: a program that listens to what is for other machines"
osn_report peer_hear e1000
osn_report peer_hear rtl8139
osn_report peer_hear virtio-net-pci

section "OMG-OS: a phone that shares its connection, and an adapter"
assert_eq "the machine uses the phone, then the adapter, and in the end has none" \
    "no supported card
USB 0 port 5: Test adapter (rndis) (1209:0001), network adapter
USB adapter (RNDIS) 52:54:00:12:34:56 irq=usb
4 sent, 4 answered
3 sent, 3 answered
USB 0 port 6: RNDIS/QEMU USB Network Device (0525:A4A2), network adapter
USB 0 port 5: Test adapter (rndis) (1209:0001), network adapter unplugged
USB adapter (ECM) 52:54:00:00:00:07 irq=usb
2 sent, 2 answered
USB 0 port 6: RNDIS/QEMU USB Network Device (0525:A4A2), network adapter unplugged
No network card that OMG-OS has a driver for." \
    "$(tr -d '\r' < "$OSN_W/phone.log" | grep '^\[OMG-OS\] Network: \|network adapter\|answered\|No network card' \
        | awk '/ 4 sent/ && seen++ { next } { print }' | sed 's/^\[[^ ]* //; s/^Network: //; s/, fastest.*//; s/(ECM) 40:/(ECM) 52:/')"
assert_eq "each network has given it an address, which it gives up with the network" "3 3" \
    "$(grep -c '^\[NET\] address 10\.0\.2\.15 ' "$OSN_W/phone.log") $(grep -c '^\[NET\] address given up' "$OSN_W/phone.log")"
assert_eq "a machine without any card uses the first one that somebody plugs in" "4 sent, 4 answered" \
    "$(tr -d '\r' < "$OSN_W/first.log" | sed -n 's/^\[TERM\] \(4 sent, [0-9]* answered\).*/\1/p')"
assert_eq "the phone hears that the machine is still there" "1" "$(grep -c '^ok' "$OSN_W/phone.usb")"
assert_eq "and nothing panicked" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSN_W/phone.log")"

section "OMG-OS: a wireless network"
osn_said() { tr -d '\r' < "$1" | sed -n "$2"; }
assert_eq "the machine joins it with a password, and by itself when the access point or the adapter was away" \
    "omg-wifi: the password is wrong
Connected with Home.
4 sent, 4 answered
3 sent, 3 answered
2 sent, 2 answered
Connected with Home: channel 11, -45 dBm, WPA2 and WPA3. It sends at some Mbit/s." \
    "$(osn_said "$OSN_W/wifi.log" 's/^\[TERM\] \(omg-wifi: .*\|Connected.*\|[0-9] sent, [0-9]* answered\).*/\1/p' | sed 's/sends at [0-9]* /sends at some /')"
assert_eq "as much as it can send in both directions at once does not stop it for good" "and after that 10 of 10 come back" \
    "$(osn_said "$OSN_W/wifi.log" 's/^\[TERM\] \(and after that .*\)/\1/p')"
assert_eq "what reads the frames of strangers runs as a user of its own and has given up its rights" "Uid: 104
Seccomp: 2" "$(osn_said "$OSN_W/wifi.log" 's/^\[TERM\] \(Uid:\|Seccomp:\)[[:space:]]*\([0-9]*\).*/\1 \2/p')"
assert_eq "the access point hears of one that joins it, with new keys after a while" "has another password
is in
has new keys
has the new keys for everybody
is in" "$(osn_said "$OSN_W/wifi.point" 's/.*\(has .*\|is in\)$/\1/p')"
assert_eq "and the adapters find nothing wrong with their driver" "0 complaints
0 complaints" "$(cat "$OSN_W"/wifi.*.usb | sed -n 's/.*\(complaint: .*\|[0-9][0-9]* complaints\)$/\1/p')"
assert_eq "nor does anything panic" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSN_W/wifi.log")"

section "OMG-OS: a keyboard and a mouse on Bluetooth"
assert_eq "the adapter gets the program of its maker, each time that it is plugged in" \
    "adapter: 2729 parts, 675496 bytes, as in the file
adapter: 2 settings, as in the file
adapter: 2729 parts, 675496 bytes, as in the file
adapter: 2 settings, as in the file" "$(grep '^adapter' "$OSN_W/bluetooth.room/heard")"
assert_eq "both get to know the computer, one of them with a number" \
    "Bluetooth is on, and this computer knows no device. To find some: omg-bluetooth look
Looking for Mouse.
Connected. From now on it comes by itself.
Looking for Small keyboard.
Type NUMBER on the device, and then Enter.
Connected. From now on it comes by itself." \
    "$(osn_said "$OSN_W/bluetooth.log" '/^\[TERM\] Bluetooth is on/,/^\[TERM\] Uid/p' | sed 's/^\[TERM\] //; s/Type [0-9]*/Type NUMBER/; /^Uid/d' | head -n 6)"
assert_eq "what reads the messages of strangers runs as a user of its own and has given up its rights" "Uid: 105
Seccomp: 2" "$(osn_said "$OSN_W/bluetooth.log" 's/^\[TERM\] \(Uid:\|Seccomp:\)[[:space:]]*\([0-9]*\).*/\1 \2/p')"
assert_eq "what somebody types there arrives, with Shift" "/By_RADIO: There is no such file" \
    "$(osn_said "$OSN_W/bluetooth.log" 's/^\[TERM\] \(\/By.*\)/\1/p')"
assert_eq "also after the adapter was pulled out and put in again" \
    "There is no adapter for Bluetooth.
  Mouse           C4:55:66:77:88:01  mouse       not here
  Small keyboard  C4:55:66:77:88:99  keyboard    not here
  bluetooth.sh
Bluetooth is on.
  Mouse           C4:55:66:77:88:01  mouse       connected
  Small keyboard  C4:55:66:77:88:99  keyboard    connected" \
    "$(osn_said "$OSN_W/bluetooth.log" '/There is no adapter/,$s/^\[TERM\] \(There is no a.*\|  [MSb].*\|Bluetooth is on.\)/\1/p' | sed 's/, battery.*//; s/sh  *[0-9]* B/sh/')"
assert_eq "and nothing panicked" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSN_W/bluetooth.log")"

section "OMG-OS: headphones on Bluetooth"
assert_eq "they are the sound card, and a program that plays on them knows that it is heard later" \
    "No sound card
Looking for Headphones.
Connected. From now on it comes by itself.
* bluetooth-headphones  50 %    Headphones
late, by more than a tenth of a second
Headphones  66:77:88:99:AA:BB  headphones  connected" \
    "$(osn_said "$OSN_W/headphones.log" '/^\[TERM\] No sound card/,/^\[TERM\] That was all/s/^\[TERM\] *//p' | sed '/^$/d; /^Bluetooth is on/d; /^That was all/d; s/^late by [1-9][0-9][0-9][0-9]* ms$/late, by more than a tenth of a second/')"
assert_eq "what they have got is what was played, and as loud as somebody wanted it" \
    "1: can play
1: has the volume 104
1: has the volume 64
1: hears 400 Hz
1: is chosen, with 51 bits
1: starts" "$(if grep -q '1: hears 400 Hz' "$OSN_W/headphones.room/heard"; then sed '/rests/d; /hears 400 Hz/!{/hears/d}' "$OSN_W/headphones.room/heard"; else sed '/rests/d' "$OSN_W/headphones.room/heard"; fi | LC_ALL=C sort -u)"
assert_eq "and nothing panicked" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSN_W/headphones.log")"

section "OMG-OS: several network cards, and one that does not interrupt"
osn_cards() { grep '^\[OMG-OS\] Network: \|^\[NET\] address fe80\|answered' "$OSN_W/$1.log" | tr -d '\r' | sed 's/^\[[^ ]* //; s/, fastest.*//; s/ irq=[0-9][0-9]*/ irq/'; }
assert_eq "the card with the cable is used, and the other when the cable is moved" \
    "Network: Realtek RTL8139C+ 52:54:00:00:00:01 irq, card 1 of 2
Network: Intel 82576 52:54:00:00:00:02 irq=message, card 2 of 2
address fe80::5054:ff:fe00:2/64
Network: Realtek RTL8139C+ 52:54:00:00:00:01 irq, card 1 of 2
address fe80::5054:ff:fe00:1/64
4 sent, 4 answered" "$(osn_cards cables)"
assert_eq "a card whose interrupts get lost is looked at instead" "1 3" \
    "$(grep -c 'WARN: the interrupts of the network card get lost' "$OSN_W/deaf.log") $(grep -c '^\[TERM\] 4 sent, 4 answered' "$OSN_W/deaf.log")"
assert_eq "and nothing panicked" "" "$(cat "$OSN_W/cables.log" "$OSN_W/deaf.log" | grep '^\[FAULT\]\|^\[PANIC\]\|BUG:')"

section "OMG-OS: computers find each other by their names (tools/names)"
osn_named() { sed -n "s/^\[TERM\] $2/$3/p" "$OSN_W/names-$1.log" | tr -d '\r' | tail -n 1; }
osn_two=$(sed -n 's/^\[NET\] address \(10[0-9.]*\) .*/\1/p' "$OSN_W/names-two.log" | head -n 1)
assert_eq "ping, in the kernel, finds another computer by its name" "1 answered" "$(osn_named one '1 sent, \(1 answered\),.*' '\1')"
assert_eq "so does a program that knows nothing of all this" "$osn_two" "$(osn_named one 'found \([0-9.]*\).*' '\1')"
assert_eq "and the command" "two.local  $osn_two" "$(osn_named one '\(two.local  \)' '\1')"
assert_eq "/etc/resolv.conf names the service while it runs, and then the server again" "127.0.0.53 10.0.2.3" \
    "$(osn_named one 'nameserver \(.*\)' '\1') $(osn_named two 'nameserver \(.*\)' '\1')"
assert_eq "who goes says so" "no such name" "$(osn_named one 'two.local: \(no such name\)' '\1')"
assert_eq "and nothing panicked" "" "$(cat "$OSN_W/names-one.log" "$OSN_W/names-two.log" | grep '^\[FAULT\]\|^\[PANIC\]\|BUG:\|Traceback')"
fi
