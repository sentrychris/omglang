#!/bin/bash
# HTTP/2 below std/http and std/fetch.
#
# First the parts without a network: the packing of headers (hpack.omg) and two engines that talk to
# each other, with somebody between them who damages what they say (engines.omg). Then one program that
# is asked the same by HTTP/1.1 and by HTTP/2 (same.omg). Then clients that others have written, a server that
# others have written, and those who mean harm (attacks.omg). h2spec, nghttp2, curl, Go, Node and Chromium are
# asked where they are there. How to run one of these by hand stands at the top of its file.
#
# Ports 24030 to 24037, and some that are free.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

H2_W="$TMPDIR_TEST/http2"
H2_PKI=tests/tls/pki
mkdir -p "$H2_W"
H2_PIDS=""
unset http_proxy https_proxy all_proxy no_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY

h2_stop() {
    local pid
    for pid in $H2_PIDS; do kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; done
    H2_PIDS=""
}
trap h2_stop EXIT

# `h2_start LOG COMMAND...`: a server that says "ready". H2_PID is its process.
h2_start() {
    local log="$1" tries=0
    shift
    : >"$log"
    "$@" >"$log" 2>&1 &
    H2_PID=$!
    H2_PIDS="$H2_PIDS $H2_PID"
    while [ $tries -lt 100 ]; do
        grep -q ready "$log" && return 0
        sleep 0.1
        tries=$((tries + 1))
    done
    fail "$1 starts" "$(cat "$log")"
    return 1
}
h2_there() { command -v "$1" >/dev/null 2>&1; }
# `h2_same NAME FILE COMMAND...`: the command prints what is in FILE.
h2_same() {
    local name="$1" want="$2" got
    shift 2
    got=$(within 120 "$@" 2>&1 | tr -d '\r')
    if [ "$got" = "$(tr -d '\r' < "$want")" ]; then
        pass "$name"
    else
        fail "$name" "$(diff <(tr -d '\r' < "$want") <(echo "$got") | head -n 20)"
    fi
}
# `h2_all NAME WHO COMMAND...`: its last line is "WHO: N of N right".
h2_all() {
    local name="$1" who="$2" got
    shift 2
    got=$(within 120 "$@" 2>&1 | tr -d '\r')
    if echo "$got" | tail -n 1 | grep -qE "^$who: ([0-9]+) of \1 right$"; then
        pass "$name ($(echo "$got" | tail -n 1 | sed 's/.* of \([0-9]*\) .*/\1/'))"
    else
        fail "$name" "$(echo "$got" | grep -v '^ok' | tail -n 20)"
    fi
}

section "HTTP/2: headers, packed (RFC 7541)"
h2_same "the examples of the RFC, blocks that are wrong, 200 connections, 20,000 damaged blocks" tests/http2/hpack.expected "$OMG_NATIVE" tests/http2/hpack.omg
h2_same "the same, fewer, interpreted" tests/http2/hpack.expected "$OMG_NATIVE" --vm tests/http2/hpack.omg 3

section "HTTP/2: two engines"
h2_all "talk to each other, whatever becomes of what they say" engines "$OMG_NATIVE" tests/http2/engines.omg 200 "${HTTP2_SEED:-7}"
h2_all "the same, less, interpreted" engines "$OMG_NATIVE" --vm tests/http2/engines.omg 5
for H2_P in hpack engines; do
    if [ -z "$OMG_WINDOWS" ] && [ -n "$(omg_c_compiler)" ]; then
        if "$OMG_NATIVE" --emit-c "tests/http2/$H2_P.omg" "$H2_W/$H2_P.c" >"$H2_W/c.log" 2>&1 && "$(omg_c_compiler)" -O0 -w "$H2_W/$H2_P.c" -o "$H2_W/$H2_P-c" -lm -ldl >>"$H2_W/c.log" 2>&1; then
            if [ $H2_P = hpack ]; then h2_same "headers, through C" tests/http2/hpack.expected "$H2_W/hpack-c" 20; else h2_all "engines, through C" engines "$H2_W/engines-c" 30; fi
        else
            fail "tests/http2/$H2_P.omg builds through C" "$(tail -n 5 "$H2_W/c.log")"
        fi
    fi
    if h2_there node; then
        "$OMG_NATIVE" --emit-js "tests/http2/$H2_P.omg" "$H2_W/$H2_P.js" >/dev/null 2>&1
        if [ $H2_P = hpack ]; then h2_same "headers, as JavaScript" tests/http2/hpack.expected node "$H2_W/hpack.js" 10; else h2_all "engines, as JavaScript" engines node "$H2_W/engines.js" 10; fi
    fi
done

section "HTTP/2: the same program asked by HTTP/1.1 and by HTTP/2"
h2_same "gives the same answers" tests/http2/same.expected "$OMG_NATIVE" tests/http2/same.omg
h2_same "the same, interpreted" tests/http2/same.expected "$OMG_NATIVE" --vm tests/http2/same.omg
sed '/^headers that fetch does not send/,$d' tests/http2/same.expected >"$H2_W/same.expected"
h2_same "the same by HTTPS" "$H2_W/same.expected" "$OMG_NATIVE" tests/http2/same.omg "$H2_PKI"
if [ "${OMG_TEST_C:-}" = full ] && [ -n "$(omg_c_compiler)" ]; then
    # (the C compiler takes a minute for it)
    if "$OMG_NATIVE" --emit-c tests/http2/same.omg "$H2_W/same.c" >"$H2_W/c.log" 2>&1 && "$(omg_c_compiler)" -O0 -w "$H2_W/same.c" -o "$H2_W/same-c" -lm -ldl >>"$H2_W/c.log" 2>&1; then
        h2_same "the same, through C" tests/http2/same.expected "$H2_W/same-c"
    else
        fail "tests/http2/same.omg builds through C" "$(tail -n 5 "$H2_W/c.log")"
    fi
fi

if [ -n "$OMG_WINDOWS" ]; then
    echo "  (the rest is skipped: it starts servers beside)"
    return 0 2>/dev/null || exit 0
fi

for H2_P in app ask attacks noise; do
    build_for_test "tests/http2/$H2_P.omg" "$H2_W/$H2_P" >"$H2_W/build.log" 2>&1 || fail "tests/http2/$H2_P.omg builds" "$(tail -n 5 "$H2_W/build.log")"
done
H2_GO=""
if h2_there go; then
    for H2_P in client server; do
        if (mkdir -p "$H2_W/$H2_P" && cp "tests/http2/$H2_P.go" "$H2_W/$H2_P/" && cd "$H2_W/$H2_P" && GO111MODULE=off go build -o "../go-$H2_P" "$H2_P.go") >"$H2_W/go.log" 2>&1; then
            H2_GO=1
        else
            fail "tests/http2/$H2_P.go builds" "$(tail -n 5 "$H2_W/go.log")"
        fi
    done
fi

section "HTTP/2: clients that others have written"
h2_start "$H2_W/plain.log" "$H2_W/app" 24030 plain
h2_start "$H2_W/tls.log" "$H2_W/app" 24031 "$H2_PKI"
if h2_there curl && curl --version | grep -q HTTP2; then
    H2_CURL="curl -s -m 20 --cacert $H2_PKI/ca.pem"
    assert_eq "curl: with TLS both sides agree on it" "hello, world 2" "$($H2_CURL -w '%{http_version}' https://127.0.0.1:24031/ | tr '\n' ' ')"
    assert_eq "curl: who does not know it gets HTTP/1.1" "hello, world 1.1" "$($H2_CURL --http1.1 -w '%{http_version}' https://127.0.0.1:24031/ | tr '\n' ' ')"
    assert_eq "curl: a megabyte there and back, without TLS" "$(head -c 1000000 "$OMG_NATIVE" | cksum)" "$(head -c 1000000 "$OMG_NATIVE" | $H2_CURL --http2-prior-knowledge --data-binary @- http://127.0.0.1:24030/back | cksum)"
    assert_eq "curl: the same port talks HTTP/1.1, too" "hello, world 1.1" "$($H2_CURL -w '%{http_version}' http://127.0.0.1:24030/ | tr '\n' ' ')"
    assert_eq "curl: fifty at once" "50" "$($H2_CURL --parallel --parallel-max 50 'https://127.0.0.1:24031/wait/20?[1-50]' | grep -c waited)"
else
    echo "  (curl: skipped, there is none that knows HTTP/2)"
fi
if [ -n "$H2_GO" ]; then
    h2_all "Go: requests, bodies, windows, 300 at once, who gives up" go "$H2_W/go-client" 24031 "$H2_PKI"
else
    echo "  (Go: skipped)"
fi
if h2_there node; then
    h2_all "Node: windows, settings, priorities, resets, the end" node node tests/http2/client.js http://127.0.0.1:24030
    h2_all "the same with TLS" node node tests/http2/client.js https://127.0.0.1:24031 "$H2_PKI/ca.pem"
    if node -e 'require("playwright")' 2>/dev/null; then
        assert_eq "Chromium: 150 requests of a page at once, a large answer, cookies, one that is given up" \
            "hello, world
150 of 150, 9000000 bytes, 2, a=1; b=2, 10 lines, AbortError, by h2" "$(within 60 node tests/http2/browser.cjs https://127.0.0.1:24031 2>&1)"
    else
        echo "  (Chromium: skipped, no Playwright)"
    fi
fi
if h2_there h2load; then
    # (after a thousand the server ends a connection, and h2load makes no other)
    assert_contains "nghttp2: 8,000 requests, 100 at a time on each of 8 connections" "8000 succeeded, 0 failed, 0 errored, 0 timeout" "$(within 60 h2load -n 8000 -c 8 -m 100 http://127.0.0.1:24030/ 2>&1)"
else
    echo "  (nghttp2: skipped, no h2load)"
fi
H2_SPEC=$(command -v h2spec || true)
if [ -n "$H2_SPEC" ]; then
    assert_contains "h2spec: all that RFC 9113 and RFC 7541 want" ", 0 failed" "$(within 100 "$H2_SPEC" -h 127.0.0.1 -p 24031 -t -k -o 3 2>&1 | tail -n 1)"
else
    echo "  (h2spec: skipped, not installed: https://github.com/summerwind/h2spec)"
fi
assert_eq "the servers had nothing to complain about but what these did wrong" "ready" "$(cat "$H2_W/plain.log" "$H2_W/tls.log" | grep -v '^http: HTTP/2 with\|^http: GET /broken\|^  ' | sort -u)"

section "HTTP/2: std/fetch asks"
h2_all "our own server, by TLS" ask "$H2_W/ask" https://127.0.0.1:24031 "$H2_PKI/ca.pem"
if [ -n "$H2_GO" ]; then
    h2_start "$H2_W/go-plain.log" "$H2_W/go-server" 24032 plain && h2_all "Go's, without TLS" ask "$H2_W/ask" http://127.0.0.1:24032
    h2_start "$H2_W/go-tls.log" "$H2_W/go-server" 24033 "$H2_PKI" && h2_all "Go's, by TLS" ask "$H2_W/ask" https://127.0.0.1:24033 "$H2_PKI/ca.pem"
fi

section "HTTP/2: stopping"
if [ -n "$H2_GO" ] && h2_start "$H2_W/stop.log" "$H2_W/app" 24034 "$H2_PKI"; then
    h2_all "while 60 ask again and again, nobody is left without an answer" go "$H2_W/go-client" 24034 "$H2_PKI" "$H2_PID"
    wait "$H2_PID"
    assert_eq "and it ends well" 0 $?
fi

section "HTTP/2: those who leave in the middle, or say what makes no sense"
# (macOS has 16,000 ports, and one that was used rests for a while)
H2_MANY=10000
[ "$(uname -s)" != Darwin ] || H2_MANY=2000
if h2_start "$H2_W/noise.log" "$H2_W/app" 24036 plain; then
    h2_all "$H2_MANY of them hold up nobody, and leave nothing behind" noise "$H2_W/noise" 24036 $H2_MANY "${HTTP2_SEED:-1}"
fi
if h2_start "$H2_W/noise-tls.log" "$H2_W/app" 24037 "$H2_PKI"; then
    h2_all "$((H2_MANY / 10)) with TLS" noise "$H2_W/noise" 24037 $((H2_MANY / 10)) "${HTTP2_SEED:-1}" "$H2_PKI/ca.pem"
fi

section "HTTP/2: those who mean harm"
if h2_start "$H2_W/attacks.log" "$H2_W/app" 24035 plain '{"header_timeout_ms":500,"body_timeout_ms":700,"write_timeout_ms":800,"idle_timeout_ms":1500}'; then
    h2_all "all are thrown out, take little time and memory, and others are answered meanwhile" attacks "$H2_W/attacks" 24035 "$H2_PID"
fi
h2_stop
