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
# finish.
osn_peer() {
    local name="$1" card="$2" options="$3" run="$OSN_W/$1-$2" port peer qemu i
    shift 3
    timeout $((OSN_TIMEOUT * 4)) "$OSN_W/$name" "$@" > "$run.out" 2>&1 &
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
for osn_peer_name in peer_ip peer_ip6 peer_frag peer_tcp peer_addr; do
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

# The other machines run while this one is driven from here.
(osn_peer peer_ip e1000 "net=echo") &
osn_jobs=$!
(osn_peer peer_tcp e1000e "net=echo") &
osn_jobs="$osn_jobs $!"
(osn_peer peer_ip6 e1000e "net=echo") &
osn_jobs="$osn_jobs $!"
(osn_peer peer_frag e1000e "net=echo") &
osn_jobs="$osn_jobs $!"
(osn_peer peer_tcp e1000 "net=echo" six) &
osn_jobs="$osn_jobs $!"
# The card of virtual machines, in the dialect of the standard and in the older one.
(osn_peer peer_ip virtio-net-pci,disable-legacy=on "net=echo") &
osn_jobs="$osn_jobs $!"
(osn_peer peer_tcp virtio-net-pci,disable-modern=on "net=echo") &
osn_jobs="$osn_jobs $!"

# A web server on this computer, which the machine sees as 10.0.2.2.
osn_build=$("$OMG_NATIVE" --build tools/site/http_server.omg "$OSN_W/http_server" 2>&1)
assert_contains "the web server builds" "built:" "$osn_build"
mkdir "$OSN_W/www"
{ echo "Hello from the host"; head -c 50000 /dev/zero | tr '\0' 'x'; } > "$OSN_W/www/page.txt"
for osn_try in 1 2 3 4 5; do
    osn_http_port=$((20000 + RANDOM % 20000))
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
for osn_p in umsg uicmp urights upackets unet uroute ulong; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/os-net/$osn_p.omg"; } > "$OSN_W/$osn_p.omg"
    osn_build=$("$OMG_NATIVE" --build --raw "$OSN_W/$osn_p.omg" "$OSN_W/$osn_p" 2>&1)
    assert_contains "and $osn_p too" "built:" "$osn_build"
done
# Two servers for https. /etc/ca.pem says that the first one can be trusted.
osn_tls=""
osn_ca="$OSN_W/motd=etc/no-ca"
if command -v openssl >/dev/null 2>&1; then
    osn_ca="$OSN_W/good.pem=etc/ca.pem"
    for osn_p in good bad; do
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 30 \
            -keyout "$OSN_W/$osn_p.key" -out "$OSN_W/$osn_p.pem" -subj "/CN=$osn_p" \
            -addext "subjectAltName=IP:10.0.2.2" >/dev/null 2>&1
        for osn_try in 1 2 3 4 5; do
            osn_https_port=$((20000 + RANDOM % 20000))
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
osn_build=$("$OSN_W/build_os" --add "$osn_ca" --add "$OSN_W/http_server=bin/http_server" --add "$OSN_W/usock=bin/usock" \
    --add "$OSN_W/usys=bin/usys" --add "$OSN_W/umsg=bin/umsg" --add "$OSN_W/uicmp=bin/uicmp" --add "$OSN_W/urights=bin/urights" --add "$OSN_W/upackets=bin/upackets" --add "$OSN_W/unet=bin/unet" --add "$OSN_W/uroute=bin/uroute" --add "$OSN_W/ulong=bin/ulong" --add "$OSN_W/udns=bin/udns" --add "$OSN_W/motd=etc/motd" \
    --add "$OSN_W/network=etc/network" \
    --add "$OSN_W/www/page.txt=www/page.txt" --add "$OSN_W/www/big.bin=www/big.bin" "$OSN_W/programs-disk" 2>&1)
assert_contains "a disk image with programs builds" "OMG-OS Image Build Complete" "$osn_build"
osn_build=$("$OSN_W/build_os" --add "$OSN_W/usock=bin/usock" --add "$OSN_W/fixed=etc/network" "$OSN_W/fixed-disk" 2>&1)
assert_contains "and one with an address in /etc/network" "OMG-OS Image Build Complete" "$osn_build"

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
    osn_wait "$run.log" '^\[OMG-OS\] Desktop ready'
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
osn_address &
osn_jobs="$osn_jobs $!"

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
    osn_times="$osn_times, \"10.0.2.2:$(sed -n 's/^port //p' "$OSN_W/time.out")\""
    mv "$OSN_W/time.out" "$OSN_W/time.${osn_times##*:}"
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
    osn_wait "$run.log" '^\[OMG-OS\] Desktop ready'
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
        port=$((20000 + RANDOM % 20000))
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
    osn_wait "$log" '^\[OMG-OS\] Desktop ready'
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
    osn_type "http_server /www 8080 --quiet --host 0.0.0.0"
    osn_wait "$log" '^\[TERM\] serving files'
    sleep 0.5
    {
        timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /page.txt
        timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /big.bin
        timeout 20 "$OSN_W/usock" get 127.0.0.1 "$port" /missing
        timeout 20 "$OSN_W/usock" many 127.0.0.1 "$port" /page.txt 4
    } > "$host" 2>&1
    osn_type "^"
    osn_wait "$log" '^\[TERM\] stopped$'
    # Without --host it is for this machine only.
    osn_type "http_server /www 8080 --quiet &"
    osn_times 2 "$log" '^\[TERM\] serving files'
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

osn_wait "$OSN_LOG" '^\[OMG-OS\] Desktop ready'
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
assert_eq "and stops by itself when Ctrl+C is pressed" "1" "$(osn_said 'stopped')"
assert_eq "without --host it does not answer other computers" "0" "$(grep -c '^got status 200' "$OSN_W/programs.host.closed")"
assert_eq "connections that programs leave open are closed" "4" "$(osn_said 'leaving 25 open')"
assert_eq "it serves fifty at once" "50 of 50 $osn_page" \
    "$(sed -n 's/^\[TERM\] \([0-9]* of 50 got\)/\1/p' "$OSN_LOG" | tr -d '\r')"
if [ -n "$osn_tls" ]; then
    assert_eq "fetch gets a page over https, on a machine without RDRAND" "1 1" \
        "$(osn_said 'Status 200, 50020 bytes in ') $(osn_said ' *tls.txt  *50020 B')"
    assert_eq "but not from a server that nobody vouches for" "1" \
        "$(osn_said 'fetch: the secure connection to 10.0.2.2 failed: its certificate')"
    # shellcheck disable=SC2086
    kill $osn_tls 2>/dev/null
else
    echo "  (no openssl here: https is not tested)"
fi
assert_eq "no program failed, and nothing panicked" "" \
    "$(grep '^\[TERM\] FAIL\|^\[TERM\] Traceback\|^\[FAULT\] .* in task [^d]\|^\[PANIC\]' "$OSN_LOG" | tr -d '\r')"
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
assert_eq "a server that says something else than the others is not believed" "1" "$(osn_clock_says 'not used$' | grep -c -- '-90.0 s')"
osn_clock_off=$(($(date -u -d "$(osn_clock_says '^20..-..-.. ..:..:..$' | sed -n 2p)" +%s) - $(cat "$OSN_W/clock.now")))
assert_eq "date says what it is on this computer" "yes" "$([ "${osn_clock_off#-}" -le 2 ] && echo yes || echo "$osn_clock_off s off")"
assert_eq "no task was stopped and nothing panicked" "" \
    "$(grep '^\[FAULT\] .* in task \|^\[PANIC\]' "$OSN_W/clock.log" | tr -d '\r')"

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
fi
