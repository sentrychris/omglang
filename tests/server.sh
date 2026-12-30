#!/bin/bash
# The web server of the standard library, std/http.
#
# tests/http.sh has the ordinary things, asked by curl of a program that was written for the
# server's old place, tools/lib/http.omg. Here are the odd ones. The first three programs hold
# the server and its clients in one: what a request in exactly these bytes gets
# (requests.omg), what is answered (answers.omg), and how connections begin, wait and end
# (running.omg), with two engines that stand in for TLS (engines.omg). In waiting.omg the server
# runs beside its visitors in tasks, as with listen(). Then Go's net/http is
# asked the same some thousand odd requests, a hundred thousand damaged ones are sent, and
# clients that others have written ask for things.
#
# Ports 23000 to 23009, and some that are free.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

SV_W="$TMPDIR_TEST/server"
mkdir -p "$SV_W"
SV_PIDS=""
unset http_proxy https_proxy all_proxy no_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY

sv_stop() {
    local pid
    for pid in $SV_PIDS; do kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; done
    SV_PIDS=""
}
trap sv_stop EXIT

sv_there() { command -v "$1" >/dev/null 2>&1; }
# `sv_same NAME FILE COMMAND...`: the command prints what is in FILE.
sv_same() {
    local name="$1" want="$2" got
    shift 2
    got=$(within 120 "$@" 2>&1 | tr -d '\r')
    if [ "$got" = "$(tr -d '\r' < "$want")" ]; then
        pass "$name"
    else
        fail "$name" "$(diff <(tr -d '\r' < "$want") <(echo "$got") | head -n 20)"
    fi
}
sv_folder() { mkdir -p "$SV_W/$1"; echo "$SV_W/$1"; }

section "The web server: requests in every shape"
sv_same "what comes of them" tests/server/requests.expected "$OMG_NATIVE" tests/server/requests.omg
sv_same "the same, interpreted" tests/server/requests.expected "$OMG_NATIVE" --vm tests/server/requests.omg

section "The web server: answers, files, packing"
if [ -z "$OMG_WINDOWS" ]; then
    sv_same "what is answered" tests/server/answers.expected "$OMG_NATIVE" tests/server/answers.omg "$(sv_folder answers)"
    sv_same "the same, interpreted" tests/server/answers.expected "$OMG_NATIVE" --vm tests/server/answers.omg "$(sv_folder answers-vm)"
else
    echo "  (skipped: it makes links, and files whose names Windows does not take)"
fi

section "The web server: handlers that wait, answers in pieces, WebSockets"
sv_same "what they do" tests/server/waiting.expected "$OMG_NATIVE" tests/server/waiting.omg
# (without TLS, for whose handshakes the interpreter needs a minute)
sed '/^-- the same over TLS/,/^-- a request/{/^-- a request/!d;}' tests/server/waiting.expected > "$SV_W/waiting.expected"
sv_same "the same, interpreted" "$SV_W/waiting.expected" "$OMG_NATIVE" --vm tests/server/waiting.omg plain
if [ "${OMG_TEST_C:-}" = full ] && [ -n "$(omg_c_compiler)" ]; then
    # (the C compiler takes a minute for it)
    if "$OMG_NATIVE" --emit-c tests/server/waiting.omg "$SV_W/waiting.c" >"$SV_W/c.log" 2>&1 && "$(omg_c_compiler)" -O0 -w "$SV_W/waiting.c" -o "$SV_W/waiting-c" -lm -ldl >>"$SV_W/c.log" 2>&1; then
        sv_same "the same, through C" tests/server/waiting.expected "$SV_W/waiting-c"
    else
        fail "tests/server/waiting.omg builds through C" "$(tail -n 5 "$SV_W/c.log")"
    fi
fi

section "The web server: connections, engines of TLS, stopping"
sv_same "how they begin, wait and end" tests/server/running.expected "$OMG_NATIVE" tests/server/running.omg "$(sv_folder running)"
if [ -z "$OMG_WINDOWS" ] && [ -n "$(omg_c_compiler)" ]; then
    # (not with --target c, whose -O3 takes a minute for this one program)
    if "$OMG_NATIVE" --emit-c tests/server/running.omg "$SV_W/running.c" >"$SV_W/c.log" 2>&1 && "$(omg_c_compiler)" -O0 -w "$SV_W/running.c" -o "$SV_W/running-c" -lm -ldl >>"$SV_W/c.log" 2>&1; then
        sv_same "the same, through C" tests/server/running.expected "$SV_W/running-c" "$(sv_folder through-c)"
    else
        fail "tests/server/running.omg builds through C" "$(tail -n 5 "$SV_W/c.log")"
    fi
fi

if [ -n "$OMG_WINDOWS" ]; then
    echo "  (the rest is skipped: it starts servers beside)"
    return 0 2>/dev/null || exit 0
fi

# same.omg, which says what it has understood, for the clients below.
sv_ready=""
if build_for_test tests/server/same.omg "$SV_W/same" >"$SV_W/same.build" 2>&1 && build_for_test tests/server/noise.omg "$SV_W/noise" >>"$SV_W/same.build" 2>&1; then
    "$SV_W/same" 23001 >"$SV_W/same.log" 2>&1 &
    SV_PIDS="$!"
    for _ in $(seq 100); do
        grep -q listening "$SV_W/same.log" && { sv_ready=1; break; }
        sleep 0.1
    done
fi
if [ -z "$sv_ready" ]; then
    fail "tests/server/same.omg starts" "$(tail -n 5 "$SV_W/same.build" "$SV_W/same.log" 2>/dev/null)"
    return 0 2>/dev/null || exit 0
fi

# A connection that has ended keeps its port for a while. Linux gives it to the next one all the same,
# macOS does not, and has 16,000: the suites beside this one need some too.
sv_many=100000 sv_odd=6000
[ "$(uname -s)" != Darwin ] || sv_many=3000 sv_odd=2000

section "The web server: beside Go's net/http"
if sv_there go; then
    if (cd "$SV_W" && cp "$REPO_ROOT/tests/server/compare.go" . && go build -o compare compare.go) >"$SV_W/go.log" 2>&1; then
        got=$(within 100 "$SV_W/compare" 23001 $sv_odd "${SERVER_SEED:-1}" 2>&1)
        assert_contains "$sv_odd odd requests are taken and refused as there, or for a reason" "otherwise with a reason, 0 without" "$got"
    else
        fail "compare.go builds" "$(tail -n 5 "$SV_W/go.log")"
    fi
else
    echo "  (skipped: go not installed)"
fi

section "The web server: forms with files, beside Go's mime/multipart"
if sv_there go; then
    if (cd "$SV_W" && cp "$REPO_ROOT/tests/server/forms.go" . && go build -o forms forms.go && ./forms "${SERVER_SEED:-1}" 20000 forms.cases forms.want) >"$SV_W/forms.log" 2>&1; then
        got=$("$OMG_NATIVE" tests/server/forms.omg "$SV_W/forms.cases" "$SV_W/forms.want" 2>&1)
        assert_contains "20000 of them, half of them damaged, are read as there or refused" " 0 read otherwise" "$got"
    else
        fail "forms.go builds" "$(tail -n 5 "$SV_W/forms.log")"
    fi
else
    echo "  (skipped: go not installed)"
fi

section "The web server: clients that others have written"
if sv_there curl; then
    sv_curl() { curl -s -m 20 "$@" "http://127.0.0.1:23001$SV_PATH" 2>&1; }
    SV_PATH=/long
    assert_eq "curl: packed with gzip and opened again" "$(sv_curl)" "$(sv_curl --compressed)"
    SV_PATH=/json
    assert_eq "curl: a body of 90,000 bytes, after Expect" 90000 "$(head -c 89998 /dev/zero | tr '\0' x | sed 's/.*/"&"/' | sv_curl --data-binary @- -H 'Expect: 100-continue' | wc -c | tr -d ' ')"
    SV_PATH=/files/talk.omg
    assert_eq "curl: a file in two parts" "$(cksum < tests/server/talk.omg)" "$({ sv_curl -r 0-999; sv_curl -r 1000-; } | cksum)"
    SV_PATH=/parts
    assert_eq "curl: a form with files" "[{\"a\":[\"é\",\"two\"]},[[\"f\",\"talk.omg\",\"text/x\",$(wc -c < tests/server/talk.omg | tr -d ' '),\"$(sha256sum < tests/server/talk.omg | cut -c1-64)\"],[\"g\",\"q\\\"r.txt\",\"application/octet-stream\",0,\"$(sha256sum < /dev/null | cut -c1-64)\"]]]" \
        "$(sv_curl -F 'a=é' -F 'a=two' -F 'f=@tests/server/talk.omg;type=text/x' -F 'g=@/dev/null;type=application/octet-stream;filename="q\"r.txt"')"
    assert_eq "curl: a form that ends in the middle" "the form is broken: it ends in the middle" "$(printf -- '--x\r\nContent-Disposition: form-data; name="a"\r\n\r\nb' | sv_curl --data-binary @- -H 'Content-Type: multipart/form-data; boundary=x')"
    SV_PATH=/p
    assert_contains "curl: HTTP/1.0" "GET /p" "$(sv_curl --http1.0)"
fi
if sv_there python3; then
    assert_eq "Python: http.client and urllib, 20 connections at once" "all as it should be" "$(within 60 python3 tests/server/clients.py 23001 2>&1)"
fi
if sv_there node; then
    assert_eq "Node: fetch, 300 requests at once" "all as it should be" "$(within 60 node tests/server/clients.js 23001 2>&1)"
fi

section "The web server: damaged requests"
got=$(within 100 "$SV_W/noise" 23001 $sv_many "${SERVER_SEED:-1}" 2>&1)
assert_eq "$sv_many of them, and every answer is whole" "$sv_many requests, 0 answers that are wrong" "$(echo "$got" | tail -n 2 | head -n 1)"
assert_eq "nothing in the server has failed" "http: listening on http://127.0.0.1:23001" "$(sort -u "$SV_W/same.log")"
sv_stop
