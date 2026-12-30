#!/bin/bash
# WebSockets of the standard library: std/websocket over real connections.
#
# The protocol itself, with the examples of the RFCs and all that breaks the rules, is in
# tests/conformance/websocket.omg, for every back end. Here the client talks to a server in Python
# (server.py, which packs with zlib and lies as it is told), the server (echo.omg) is visited by
# our client, by Node's and, where there is Playwright, by Chromium.
#
# Autobahn's cases are not in here: they take a quarter of an hour. With its "wstest":
#
#     bin/omg tests/websocket/echo.omg 24011 copies         # and wstest -m fuzzingclient, or
#     bin/omg tests/websocket/client.omg autobahn ws://127.0.0.1:9001    # at wstest -m fuzzingserver
#
# Ports 24011 to 24017.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

WS_W="$TMPDIR_TEST/websocket"
mkdir -p "$WS_W"
WS_PIDS=""
unset http_proxy https_proxy all_proxy no_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY

ws_stop() {
    local pid
    for pid in $WS_PIDS; do kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; done
    WS_PIDS=""
}
trap ws_stop EXIT

# `ws_start LOG COMMAND...`: starts a server and waits until it says that it is ready.
ws_start() {
    local log="$1" tries=0
    shift
    : >"$log"
    "$@" >"$log" 2>&1 &
    WS_PIDS="$WS_PIDS $!"
    while [ $tries -lt 100 ]; do
        grep -qE 'ready|^http:' "$log" && return 0
        sleep 0.1
        tries=$((tries + 1))
    done
    fail "$1 starts" "$(cat "$log")"
    return 1
}
ws_there() { command -v "$1" >/dev/null 2>&1; }
# `ws_same NAME FILE COMMAND...`: the command prints what is in FILE.
ws_same() {
    local name="$1" want="$2" got
    shift 2
    got=$(within 120 "$@" 2>&1 | tr -d '\r')
    if [ "$got" = "$(tr -d '\r' < "$want")" ]; then
        pass "$name"
    else
        fail "$name" "$(diff <(tr -d '\r' < "$want") <(echo "$got") | head -n 20)"
    fi
}

# Copies of a program are another thing on Windows, and nobody has tried this there yet.
if [ -n "$OMG_WINDOWS" ]; then
    echo "  (skipped: not tried on Windows yet)"
else

for WS_P in echo client noise; do
    build_for_test "tests/websocket/$WS_P.omg" "$WS_W/$WS_P" >"$WS_W/build.log" 2>&1 || fail "tests/websocket/$WS_P.omg builds" "$(tail -n 5 "$WS_W/build.log")"
done

section "Damage"
assert_eq "20000 conversations with damage in them end well or with an error of their own" "strange: 0" "$(within 120 "$WS_W/noise" 5 20000 2>&1 | tail -n 1)"

section "The client"
if ws_there python3; then
    ws_start "$WS_W/server.log" python3 -I tests/websocket/server.py 24011 &&
        ws_same "messages of all kinds, packed too, and servers that lie or say nothing" tests/websocket/answers.expected "$WS_W/client" answers 127.0.0.1:24011
    assert_eq "who breaks the rules is told so" "told 8 1002 there is no frame of the kind 3" "$(grep told "$WS_W/server.log")"
    ws_same "the same, interpreted" tests/websocket/answers.expected "$OMG_NATIVE" --vm tests/websocket/client.omg answers 127.0.0.1:24011 small
    if ws_start "$WS_W/proxy.log" python3 tests/fetch/proxy.py 24016; then
        assert_eq "through a proxy that the environment names" "/: 0 wrong, 4000 enough" "$(http_proxy=http://127.0.0.1:24016 within 60 "$WS_W/client" back 127.0.0.1:24011 2>&1)"
        assert_eq "which was asked for a connection" "ready
CONNECT 127.0.0.1:24011 HTTP/1.1 | nobody" "$(cat "$WS_W/proxy.log")"
    fi
else
    echo "  (skipped: python3 not installed)"
fi

section "The server"
if ws_start "$WS_W/echo.log" "$WS_W/echo" 24012 copies; then
    ws_same "visitors who may come, may not, and have something else in mind; 50 at once" tests/websocket/visits.expected "$WS_W/client" visits 127.0.0.1:24012
fi
if ws_start "$WS_W/vm.log" "$OMG_NATIVE" --vm tests/websocket/echo.omg 24013 copies; then
    ws_same "the same, both interpreted" tests/websocket/visits.expected "$OMG_NATIVE" --vm tests/websocket/client.omg visits 127.0.0.1:24013 small
fi
if ws_start "$WS_W/quick.log" "$WS_W/echo" 24014 copies timeout_ms=700 ping_ms=300; then
    assert_eq "who says nothing is not waited for" "
HTTP/1.1 101" "$(within 60 "$WS_W/client" silence 127.0.0.1:24014 2>&1)"
    sleep 0.5
    assert_eq "and why" "ready
NetError.Timeout: HOST: the time for it is over
NetError.Closed: HOST: the other side is silent, and does not answer a ping either" "$(sed 's/127.0.0.1:[0-9]*/HOST/' "$WS_W/quick.log")"
fi
for mode in "" --vm; do
    ws_same "names that a server goes by${mode:+, interpreted}" tests/websocket/names.expected "$OMG_NATIVE" $mode tests/websocket/names.omg
done
WS_PKI=tests/tls/pki
if ws_start "$WS_W/secure.log" "$WS_W/echo" 24018 copies protocols=chat "secure=$WS_PKI"; then
    assert_eq "through TLS, and only when the certificate is right" "/: 0 wrong, 4000 
NetError.Timeout: wss://HOST/: no message in 150 ms, true
still here
NetError.Tls
NetError.Tls" "$(within 60 "$WS_W/client" secure 127.0.0.1:24018 "$WS_PKI" 2>&1)"
    if ws_there node && node -e 'process.exit(typeof WebSocket == "function" ? 0 : 1)'; then
        printf '%s\n' "open chat permessage-deflate; server_no_context_takeover; client_no_context_takeover" "0 wrong" "closed 4001 as you say true" "closed 4002  true" "no connection" >"$WS_W/others.want"
        ws_same "Node's client through TLS" "$WS_W/others.want" env NODE_EXTRA_CA_CERTS="$WS_PKI/ca.pem" node tests/websocket/client.mjs wss://127.0.0.1:24018/
    fi
fi
if ws_start "$WS_W/known.log" "$WS_W/echo" 24019 copies "known=$WS_PKI"; then
    assert_eq "a server that knows its visitors by their certificates" "visitor: /: 0 wrong, 4000 
stranger: turned away
: turned away" "$(within 60 "$WS_W/client" known 127.0.0.1:24019 "$WS_PKI" 2>&1)"
fi
if ws_start "$WS_W/chat.log" "$OMG_NATIVE" examples/chat.omg 24017; then
    assert_eq "examples/chat.omg gives a page, and tells all what one says" "HTTP/1.1 200 OK | <!doctype html><meta charset=utf-8><title>Chat</title>
 is here, 1 in all
 is here, 2 in all
: hello
 has left" "$(within 60 "$WS_W/client" chat 127.0.0.1:24017 2>&1)"
fi

section "Other people's clients"
printf '%s\n' "open chat permessage-deflate; server_no_context_takeover; client_no_context_takeover" "0 wrong" "closed 4001 as you say true" "closed 4002  true" "no connection" >"$WS_W/others.want"
if ws_start "$WS_W/others.log" "$WS_W/echo" 24015 copies protocols=chat; then
    if ws_there node && node -e 'process.exit(typeof WebSocket == "function" ? 0 : 1)'; then
        ws_same "Node's" "$WS_W/others.want" node tests/websocket/client.mjs ws://127.0.0.1:24015/
    else
        echo "  (Node's: skipped, no node, or one without a WebSocket)"
    fi
    if ws_there node && node -e 'require("playwright")' 2>/dev/null; then
        { echo "426 here is a WebSocket, and no page"; cat "$WS_W/others.want"; echo "closed 1006"; } >"$WS_W/browser.want"
        ws_same "Chromium's, and a page from elsewhere stays outside" "$WS_W/browser.want" node tests/websocket/browser.cjs 127.0.0.1:24015
    else
        echo "  (Chromium's: skipped, no Playwright)"
    fi
fi
ws_stop

fi
