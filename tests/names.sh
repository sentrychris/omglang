#!/bin/bash
# Finding computers by their names (tools/names): what the service does on a network
# with other computers and name servers that is made up; then the program itself, twice,
# on this computer, with a name server for the zone "test". On OMG OS, where all programs
# ask it, it is tested by tests/os-net.sh and tests/os-system.sh.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

NM="$TMPDIR_TEST/names"
NM_PIDS=""

section "Finding computers by their names (tools/names)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

mkdir -p "$NM"
assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tools/names/namesd.omg 2>&1)"
for part in tools/names/namesd tests/names/logic tests/names/server tests/names/flood; do
    assert_contains "$part.omg builds" "built" "$("$OMG_NATIVE" --build "$part.omg" "$NM/$(basename "$part")" 2>&1)"
done

# Each line is a check of its own.
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*) fail "made up: ${line%%: FAILED*}" "$line" ;;
        *) pass "made up: $line" ;;
    esac
done < <("$NM/logic" 2>&1; echo "it got to the end, exit code $?")

# nm_wait <file> <pattern>
nm_wait() {
    local i
    for ((i = 0; i < 100; i++)); do
        grep -q -- "$2" "$1" 2> /dev/null && return 0
        sleep 0.1
    done
    return 1
}

timeout 300 "$NM/server" > "$NM/server.out" 2>&1 &
NM_PIDS="$!"
nm_wait "$NM/server.out" '^port '
nm_server=$(sed -n 's/^port //p' "$NM/server.out")

# This computer's address, and that others can be reached there.
nm_address=$(hostname -I 2> /dev/null | tr ' ' '\n' | grep -m 1 '^[0-9.]*$')
nm_near=$((41000 + RANDOM % 9000))

# nm_start <name>: a service for a computer with this name. Sets nm_port and nm_pid.
nm_start() {
    local root="$NM/$1" try
    mkdir -p "$root/proc/net" "$root/proc/sys/kernel" "$root/etc" "$root/run"
    echo "$1" > "$root/proc/sys/kernel/hostname"
    printf 'card Test\nlink up\nstate ok\naddress %s/24\ndns 127.0.0.1\n' "${nm_address:-10.0.0.1}" > "$root/proc/net/status"
    for try in 1 2 3 4 5; do
        nm_port=$((20000 + RANDOM % 20000))
        timeout 300 "$NM/namesd" --root "$root" --port "$nm_port" --near-port "$nm_near" --server-port "$nm_server" > "$root/log" 2>&1 &
        nm_pid=$!
        for ((i = 0; i < 100; i++)); do
            [ -e "$root/run/names/status.json" ] && return 0
            kill -0 "$nm_pid" 2> /dev/null || break
            sleep 0.1
        done
    done
    return 1
}
printf '# by hand\n10.0.0.9 nas nas.lan\n2001:db8::9\tnas # and by IPv6\n' > "$NM/hosts"
mkdir -p "$NM/one/etc"
cp "$NM/hosts" "$NM/one/etc/hosts"
nm_start one
nm_one=$nm_port
nm_one_pid=$nm_pid
nm_start two
nm_two_pid=$nm_pid
NM_PIDS="$NM_PIDS $nm_one_pid $nm_two_pid"

nm() { "$NM/namesd" --root "$NM/one" --port "$nm_one" "$@" 2>&1; }

assert_eq "a name that the server knows" "www.test  192.0.2.1
www.test  2001:db8::1" "$(nm find www.test)"
assert_eq "with other letters" "WWW.Test  192.0.2.1" "$(nm find WWW.Test A)"
assert_eq "it is asked once for each kind" "www.test 1
www.test 28" "$(grep '^www' "$NM/server.out")"
assert_eq "one that it does not know" "namesd: there is no other.test" "$(nm find other.test)"
assert_eq "a long answer comes over TCP, and goes on that way" "40 large.test 16
large.test 16 tcp" "$(nm find large.test txt | grep -c '^large.test  text [0-9]*, xxx') $(grep '^large' "$NM/server.out")"
assert_eq "who asks much and does not listen stops nobody" "2000 answers to 2000 questions
www.test  192.0.2.1" "$(timeout 60 "$NM/flood" "$nm_one" large.test; nm find www.test A)"
assert_eq "names in /etc/hosts" "nas  10.0.0.9
nas  2001:db8::9
10.0.0.9  nas" "$(nm find nas; nm find 10.0.0.9)"
assert_eq "this computer" "localhost  127.0.0.1
localhost  ::1
one  ${nm_address:-10.0.0.1}
127.0.0.1  localhost" "$(nm find localhost; nm find one; nm find 127.0.0.1)"
assert_eq "what is no name" "namesd: a..b is not a name" "$(nm find a..b)"
assert_eq "a kind that there is not" "namesd: there is no kind X, only A, NS, CNAME, SOA, PTR, MX, TXT, AAAA, SRV, ANY" "$(nm find www.test x)"

if [ -n "$nm_address" ] && nm_wait "$NM/one/log" 'one.local' && nm_wait "$NM/two/log" 'two.local'; then
    assert_eq "it says under which name others find it" "Others on the network find this computer as one.local.
Name servers: 127.0.0.1" "$(nm status)"
    assert_eq "one computer finds the other" "two.local  $nm_address" "$(nm find two.local)"
    assert_eq "and nobody offers printers" "Nobody on this network offers _ipp._tcp." "$(nm list _ipp._tcp)"
    nm visible no
    nm_wait "$NM/one/run/names/status.json" '"state":"off"'
    assert_eq "a computer that does not want to be found" "Others on the network do not find this computer by its name.
Name servers: 127.0.0.1" "$(nm status)"
    printf 'visible = "maybe"\n' > "$NM/one/etc/names.toml"
    nm_wait "$NM/one/log" 'names.toml'
    assert_eq "a mistake in the settings is told" "/etc/names.toml: visible has to be true or false" "$(grep names.toml "$NM/one/log")"
else
    echo "  (this computer has no network, so nobody is looked for there)"
fi

# The end.
nm_worker=$(ps -o pid= --ppid "$nm_two_pid" | head -n 1)
nm_worker=$(ps -o pid= --ppid "${nm_worker:-$nm_two_pid}" | head -n 1)
kill "${nm_worker:-0}" 2> /dev/null
wait "$nm_two_pid" 2> /dev/null
assert_eq "when the part that does the work ends, so does the rest" "1 namesd: the part that does the work has ended" \
    "$? $(tail -n 1 "$NM/two/log")"
kill "$nm_one_pid"
wait "$nm_one_pid" 2> /dev/null
sleep 0.2
assert_eq "it stops when it is told to, all of it" "" "$(pgrep -f "$NM/namesd")"
assert_eq "and then says so" "namesd: it does not run, see: service names" "$(nm status)"
assert_eq "nothing went wrong meanwhile" "" "$(grep 'mistake in the program\|Traceback' "$NM/one/log" "$NM/two/log")"
# shellcheck disable=SC2086
kill $NM_PIDS 2> /dev/null
wait 2> /dev/null
