#!/bin/bash
# TLS of the standard library: std/tls, its engine for both sides, and the connections on it.
#
# Two engines talk to each other in memory (tests/tls/engines_test.omg), also while somebody on the
# way damages what they say or one of them lies (noise.omg). Then ours talk to those of others:
# OpenSSL, Go, Node, Python and curl, each where it is there. The certificates are in tests/tls/pki.
#
# Ports 22000 to 22099. See tests/tls/README.md.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

TS_W="$TMPDIR_TEST/tls"
TS_PKI="$REPO_ROOT/tests/tls/pki"
mkdir -p "$TS_W"
TS_PIDS=""
unset http_proxy https_proxy all_proxy no_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY

ts_stop() {
    local pid
    for pid in $TS_PIDS; do kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; done
    TS_PIDS=""
}
trap ts_stop EXIT
ts_there() { command -v "$1" >/dev/null 2>&1; }

# `ts_start LOG WORD COMMAND...`: starts a server and waits until its log has the word.
ts_start() {
    local log="$1" word="$2" tries=0
    shift 2
    # not the word of the one before
    rm -f "$log"
    "$@" >"$log" 2>&1 &
    TS_PIDS="$TS_PIDS $!"
    while [ $tries -lt 200 ]; do
        grep -q "$word" "$log" 2>/dev/null && return 0
        sleep 0.05
        tries=$((tries + 1))
    done
    fail "$1 starts" "$(cat "$log")"
    return 1
}
# `ts_right NAME LAST COMMAND...`: the last line says that all of its answers were right.
ts_right() {
    local name="$1" what="$2" got last
    shift 2
    got=$(within 300 "$@" 2>&1 | tr -d '\r')
    last=$(printf '%s\n' "$got" | tail -n 1)
    if [[ "$last" =~ ^$what:\ ([0-9]+)\ of\ ([0-9]+)\ right$ ]] && [ "${BASH_REMATCH[1]}" = "${BASH_REMATCH[2]}" ] && [ "${BASH_REMATCH[1]}" -gt 0 ]; then
        pass "$name: ${BASH_REMATCH[1]} answers"
    else
        fail "$name" "$(printf '%s\n' "$got" | tail -n 15 | cut -c1-400)"
    fi
}
# `ts_key NAME`: the options for a certificate, and `ts_id NAME` those of openssl.
ts_key() { printf '"cert":"%s/%s.pem","key":"%s/%s.key"' "$TS_PKI" "$1" "$TS_PKI" "$1"; }
ts_id() { echo "-cert $TS_PKI/$1.pem -key $TS_PKI/$1.key"; }

section "TLS (std/tls)"

for ts_f in std/tls.omg std/tls/engine.omg std/tls/client.omg std/tls/server.omg std/tls/words.omg std/tls/groups.omg tests/tls/engines_test.omg tests/tls/noise.omg; do
    "$OMG_NATIVE" --check "$ts_f" 2>&1
done > "$TS_W/check.txt"
assert_eq "the engine and its parts have no wrong types" "" "$(tr -d '\r' < "$TS_W/check.txt")"

for ts_f in engines_test noise serve ask lines_test; do
    if ! build_for_test "tests/tls/$ts_f.omg" "$TS_W/$ts_f" >"$TS_W/$ts_f.log" 2>&1; then fail "tests/tls/$ts_f.omg builds" "$(tail -n 5 "$TS_W/$ts_f.log")"; fi
done

ts_right "two engines, with all versions, ciphers, groups and keys, byte by byte and in any pieces" engines "$TS_W/engines_test" "$TS_PKI"
# These two are slow, and go on beside the others.
"$OMG_NATIVE" --vm tests/tls/engines_test.omg "$TS_PKI" one > "$TS_W/vm.txt" 2>&1 &
TS_VM=$!
TS_JS=""
if ts_there node && "$OMG_NATIVE" --emit-js tests/tls/engines_test.omg "$TS_W/engines.js" >/dev/null 2>&1; then
    node "$TS_W/engines.js" "$TS_PKI" few > "$TS_W/js.txt" 2>&1 &
    TS_JS=$!
fi
if [ -z "$OMG_WINDOWS" ]; then
    ts_right "connections: much data, waiting, time limits, lines that are cut" lines "$TS_W/lines_test" "$TS_PKI"
fi

# What is damaged on the way, or comes from a liar, ends in a NetError.Tls. A longer run:
# tests/tls/noise.omg <seed> <how many> tests/tls/pki
"$TS_W/noise" 1 750 "$TS_PKI" > "$TS_W/noise1.txt" 2>&1 &
ts_n=$!
"$TS_W/noise" 2 750 "$TS_PKI" > "$TS_W/noise2.txt" 2>&1
wait $ts_n
assert_eq "damage in 1,500 handshakes is noticed, and nothing else happens" "750 cases, wrong: 0
750 cases, wrong: 0" "$(cat "$TS_W/noise1.txt" "$TS_W/noise2.txt" | tr -d '\r')"
assert_eq "no handshake succeeds in which one byte was another one" "wrong: 0" "$("$TS_W/noise" each 29 "$TS_PKI" 2>&1 | tr -d '\r' | sed 's/^[0-9]* bytes, //')"

wait $TS_VM
ts_right "two engines on the interpreter" engines cat "$TS_W/vm.txt"
if [ -n "$TS_JS" ]; then
    wait $TS_JS
    ts_right "two engines in JavaScript" engines cat "$TS_W/js.txt"
fi

if [ -n "$OMG_WINDOWS" ]; then return 0 2>/dev/null || exit 0; fi

# --- OpenSSL --------------------------------------------------------------------------------------------

if openssl version 2>/dev/null | grep -q '^OpenSSL 3'; then
    ts_start "$TS_W/serve.log" ready "$TS_W/serve" 22000 -1 \
        "{$(ts_key p256),\"protocols\":[\"h2\",\"http/1.1\"],\"names\":[{$(ts_key rsa)},{$(ts_key other)},{$(ts_key p384)},{$(ts_key p521)}]}" web
    # ts_asks OPTIONS: what openssl's client says about a connection to it
    ts_asks() {
        local got
        got=$(printf 'GET / HTTP/1.1\r\n\r\n' | within 10 openssl s_client -ign_eof -connect 127.0.0.1:22000 -CAfile "$TS_PKI/ca.pem" -verify_return_error "$@" 2>&1 |
            sed -n -E 's/^New, (TLSv[0-9.]+), Cipher is (.*)/\1 \2/p; s/^Server Temp Key: (ECDH, )?([A-Za-z0-9]+).*/\2/p; s/^Peer signature type: //p; s/^Peer signing digest: //p; s/^ALPN protocol: /ALPN /p; s/.*alert number /alert /p; s/.*visitor none.*/page/p' |
            tr '\n' ' ')
        echo "$*: $got"
    }
    assert_eq "openssl's client gets what it asks for from our server" \
"$(sed 's/$/ /' tests/tls/want/s_client.txt)" \
"$(while read -r ts_o; do ts_asks $ts_o; done < <(sed 's/: .*//' tests/tls/want/s_client.txt))"
    ts_stop
    ts_start "$TS_W/serve.log" ready "$TS_W/serve" 22005 1 "{$(ts_key p256)}"
    assert_eq "new keys in the middle, when openssl's client asks for them and when it only has some" "one KEYUPDATE two KEYUPDATE three " \
        "$( (echo one; sleep 0.3; echo K; sleep 0.3; echo two; sleep 0.3; echo k; sleep 0.3; echo three; sleep 0.3) |
            within 10 openssl s_client -connect 127.0.0.1:22005 -CAfile "$TS_PKI/ca.pem" -tls1_3 2>&1 | grep -E '^(one|two|three|KEYUPDATE)' | tr '\n' ' ')"
    ts_stop
    ts_start "$TS_W/serve.log" ready "$TS_W/serve" 22006 -1 "{$(ts_key p256)}" web
    for ts_n in "-sess_out" "-sess_in" "-groups P-256 -sess_in"; do
        printf 'GET / HTTP/1.1\r\n\r\n' | within 10 openssl s_client -ign_eof -connect 127.0.0.1:22006 -servername site.test -CAfile "$TS_PKI/ca.pem" -tls1_3 $ts_n "$TS_W/session.pem" 2>&1 |
            sed -n 's/^\(New\|Reused\), TLS.*/\1/p; s/.*visitor none\(.*\)<.*/page\1/p'
    done > "$TS_W/again.txt"
    assert_eq "openssl's client comes back with our ticket, also with another group" "New page Reused page, with a ticket Reused page, with a ticket " "$(tr '\n' ' ' < "$TS_W/again.txt")"
    ts_stop
    ts_start "$TS_W/s_server.log" ACCEPT openssl s_server -accept 127.0.0.1:22007 -rev $(ts_id p256) -tls1_3
    assert_eq "our client comes back with openssl's tickets, each used once" "TLS 1.3, ChaCha20-Poly1305, protocol none
ollah

TLS 1.3, ChaCha20-Poly1305, protocol none, with a ticket
ollah

TLS 1.3, ChaCha20-Poly1305, protocol none, with a ticket
ollah" "$("$TS_W/ask" site.test@127.0.0.1 22007 "{\"ca\":\"$TS_PKI/ca.pem\"}" hallo 3 2>&1 | tr -d '\r')"
    ts_stop

    # Our client and openssl's server, which sends back each line backwards.
    ts_asked() { # <our options> <host> <openssl's options...>
        local options="$1" host="$2"
        shift 2
        ts_start "$TS_W/s_server.log" ACCEPT openssl s_server -accept 127.0.0.1:22001 -naccept 1 -rev "$@" || return
        within 10 "$TS_W/ask" "$host@127.0.0.1" 22001 "{\"ca\":\"$TS_PKI/ca.pem\"$options}" hallo 2>&1 | tr '\n' ' ' | sed 's/ *$//; s/its certificate is for .*/its certificate is for another name/'
        echo
        ts_stop
    }
    assert_eq "our client gets what it asks for from openssl's server" "$(cat tests/tls/want/s_server.txt)" "$(
        for ts_k in p256 p384 p521 rsa; do for ts_v in 1_3 1_2; do ts_asked "" site.test $(ts_id $ts_k) -tls$ts_v; done; done
        for ts_g in P-256 P-384 P-521; do ts_asked "" site.test $(ts_id rsa) -tls1_3 -groups $ts_g; ts_asked "" site.test $(ts_id rsa) -tls1_2 -groups $ts_g; done
        ts_asked "" site.test $(ts_id p256) -tls1_3 -ciphersuites TLS_AES_128_GCM_SHA256
        ts_asked "" site.test $(ts_id p256) -tls1_3 -ciphersuites TLS_AES_256_GCM_SHA384
        ts_asked "" site.test $(ts_id p256) -tls1_2 -cipher ECDHE-ECDSA-AES128-GCM-SHA256
        ts_asked "" site.test $(ts_id rsa) -tls1_2 -cipher ECDHE-RSA-AES256-GCM-SHA384
        ts_asked "" site.test $(ts_id p256) -tls1_2 -cipher ECDHE-ECDSA-AES128-SHA
        ts_asked "" site.test $(ts_id p256) -tls1_1 -cipher ALL:@SECLEVEL=0
        ts_asked ',"versions":["TLS 1.2"]' site.test $(ts_id p256)
        ts_asked ',"protocols":["h2","http/1.1"]' site.test $(ts_id p256) -alpn http/1.1
        ts_asked "" wrong.test $(ts_id p256)
        for ts_v in 1_3 1_2; do
            for ts_k in visitor visitor-rsa stranger; do ts_asked ",$(ts_key $ts_k)" site.test $(ts_id p256) -tls$ts_v -Verify 1 -CAfile "$TS_PKI/ca.pem" -verify_return_error; done
            ts_asked "" site.test $(ts_id p256) -tls$ts_v -verify 1 -CAfile "$TS_PKI/ca.pem"
            ts_asked "" site.test $(ts_id p256) -tls$ts_v -Verify 1 -CAfile "$TS_PKI/ca.pem"
        done)"
fi

# --- others ----------------------------------------------------------------------------------------------

ts_start "$TS_W/web.log" ready "$TS_W/serve" 22002 -1 "{$(ts_key p256),\"protocols\":[\"http/1.1\"],\"names\":[{$(ts_key other)}]}" web
if ts_there python3; then
    assert_eq "Python's client and our server" "TLSv1.3 http/1.1 1
TLSv1.2 http/1.1 1" "$(python3 -I tests/tls/others.py "$TS_PKI" 22002 2>&1)"
fi
if ts_there node; then
    assert_eq "Node's client and our server" "TLSv1.3 http/1.1 true 1
TLSv1.2 http/1.1 true 1" "$(node tests/tls/others.js "$TS_PKI" 22002 2>&1)"
fi
if ts_there curl && curl --version | grep -q OpenSSL; then
    assert_eq "curl gets a page of each name" "name site.test name other.test " "$(for ts_h in site.test other.test; do
        curl -sS --max-time 10 --resolve $ts_h:22002:127.0.0.1 --cacert "$TS_PKI/ca.pem" https://$ts_h:22002/ 2>&1 | grep -o 'name [a-z.]*' | tr '\n' ' '; done)"
fi
ts_stop

# Go 1.24 to 1.26 leave X25519MLKEM768 out for programs without a go.mod.
export GODEBUG=tlsmlkem=1
if ts_there go && (cd tests/tls && GOFLAGS=-mod=mod GO111MODULE=off go build -o "$TS_W/others" others.go) > "$TS_W/go.log" 2>&1; then
    ts_start "$TS_W/serve.log" ready "$TS_W/serve" 22003 -1 "{$(ts_key p256),\"protocols\":[\"http/1.1\"]}"
    ts_mlkem="1.3 mlkem"
    [ "$("$TS_W/others" mlkem)" = true ] || { ts_mlkem=""; echo "  (X25519MLKEM768 against Go: skipped, Go has it from 1.24 on)"; }
    assert_eq "Go's client and our server, ${ts_mlkem:+with X25519MLKEM768 as well, and }much data" \
        "$(for ts_v in ${ts_mlkem:+"$ts_mlkem"} "1.3 x25519" "1.3 p256" "1.3 p384" "1.3 p521" "1.2 x25519" "1.2 p256" "1.2 p384" "1.2 p521"; do
            for ts_c in false true; do echo "TLS $ts_v $ts_c: http/1.1 true"; done; done)" \
        "$("$TS_W/others" client "$TS_PKI" 22003 2>&1)"
    assert_eq "Go's client comes back with our tickets" "hallo <nil> false
hallo <nil> true
hallo <nil> true" "$("$TS_W/others" again "$TS_PKI" 22003 2>&1)"
    ts_stop
    ts_goes() { # <our options> <key> <group> <version> [visitor]
        local options="$1"
        shift
        ts_start "$TS_W/go.log" ready "$TS_W/others" server "$TS_PKI" 22004 "$@" || return
        echo "$* | $(within 10 "$TS_W/ask" site.test@127.0.0.1 22004 "{\"ca\":\"$TS_PKI/ca.pem\",\"protocols\":[\"h2\"]$options}" hallo ${TS_TIMES:-1} 2>&1 | tr '\n' ' ')| $(tail -n 1 "$TS_W/go.log")"
        ts_stop
    }
    ts_group="${ts_mlkem:+mlkem}"
    ts_group="${ts_group:-x25519}"
    assert_eq "our client and Go's server" "p256 $ts_group 1.3 | TLS 1.3, ChaCha20-Poly1305, protocol h2 hallo | TLS 1.3 site.test 0 false
rsa x25519 1.3 | TLS 1.3, ChaCha20-Poly1305, protocol h2 hallo | TLS 1.3 site.test 0 false
p384 p521 1.3 | TLS 1.3, ChaCha20-Poly1305, protocol h2 hallo | TLS 1.3 site.test 0 false
p256 $ts_group 1.3 visitor | TLS 1.3, ChaCha20-Poly1305, protocol h2 hallo | TLS 1.3 site.test 1 false
rsa p384 1.2 visitor | TLS 1.2, ChaCha20-Poly1305, protocol h2 hallo | TLS 1.2 site.test 1 false
p256 x25519 1.3 | TLS 1.3, ChaCha20-Poly1305, protocol h2 hallo TLS 1.3, ChaCha20-Poly1305, protocol h2, with a ticket hallo | TLS 1.3 site.test 0 true" "$(
        ts_goes "" p256 $ts_group 1.3
        ts_goes "" rsa x25519 1.3
        ts_goes "" p384 p521 1.3
        ts_goes ",$(ts_key visitor)" p256 $ts_group 1.3 visitor
        ts_goes ",$(ts_key visitor-rsa)" rsa p384 1.2 visitor
        TS_TIMES=2 ts_goes "" p256 x25519 1.3)"
fi
