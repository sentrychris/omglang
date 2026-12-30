#!/bin/bash
# Connections and the HTTP client of the standard library: std/net and std/fetch.
#
# What a server says is made up in tests/fetch/client.omg, where the connection is a list of
# bytes, and comes over real connections from tests/fetch/liar.py, which lies as it is told,
# from Node's HTTP server and Go's (server.js and server.go, which are asked the same things),
# from Python's, and through a small proxy. The parts that read answers are in
# tests/conformance/std_fetch.omg, for every back end.
#
# Ports 21001 to 21009.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

FT_W="$TMPDIR_TEST/fetch"
mkdir -p "$FT_W/files" "$FT_W/own" "$FT_W/www"
FT_PIDS=""
# What the environment says about proxies is for the one test that sets it.
unset http_proxy https_proxy all_proxy no_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY

ft_stop() {
    local pid
    for pid in $FT_PIDS; do kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; done
    FT_PIDS=""
}
trap ft_stop EXIT

# `ft_start LOG COMMAND...`: starts a server and waits until it says that it is ready.
ft_start() {
    local log="$1" tries=0
    shift
    : >"$log"
    "$@" >"$log" 2>&1 &
    FT_PIDS="$FT_PIDS $!"
    while [ $tries -lt 100 ]; do
        grep -q ready "$log" && return 0
        sleep 0.1
        tries=$((tries + 1))
    done
    fail "$1 starts" "$(cat "$log")"
    return 1
}
ft_there() { command -v "$1" >/dev/null 2>&1; }
# `ft_same NAME FILE COMMAND...`: the command prints what is in FILE.
ft_same() {
    local name="$1" want="$2"
    shift 2
    local got
    got=$(within 120 "$@" 2>&1 | tr -d '\r')
    if [ "$got" = "$(tr -d '\r' < "$want")" ]; then
        pass "$name"
    else
        fail "$name" "$(diff <(tr -d '\r' < "$want") <(echo "$got") | head -n 20)"
    fi
}
ft_build() {
    if ! build_for_test "tests/fetch/$1.omg" "$FT_W/$1" >"$FT_W/$1.log" 2>&1; then fail "tests/fetch/$1.omg builds" "$(tail -n 5 "$FT_W/$1.log")"; fi
}

# Copies of a program and sockets that are files are other things on Windows, and nobody has
# tried these servers there yet: only what needs no network runs.
if [ -n "$OMG_WINDOWS" ]; then
    ft_there() { return 1; }
fi

section "Connections (std/net)"
if [ -n "$OMG_WINDOWS" ]; then
    echo "  (skipped: not tried on Windows yet)"
else
    ft_build net
    ft_same "two ends, silence, 4500 connections, and what does not work" tests/fetch/net.expected "$FT_W/net" "$FT_W/files"
    ft_same "the same, interpreted" tests/fetch/net.expected "$OMG_NATIVE" --vm tests/fetch/net.omg "$FT_W/files"
    if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != c ]; then
        if "$OMG_NATIVE" --build tests/fetch/net.omg "$FT_W/net-c" --target c >"$FT_W/net-c.log" 2>&1; then
            ft_same "the same, through C" tests/fetch/net.expected "$FT_W/net-c" "$FT_W/files"
        else
            fail "std/net builds through C" "$(tail -n 5 "$FT_W/net-c.log")"
        fi
    fi
fi

# A name with two addresses, one of which says nothing. Names come from a file that only
# these programs see, which takes Linux and the right to have such a place.
printf '127.0.0.2 two.test\n127.0.0.1 two.test\n127.0.0.2 dead.test\n127.0.0.3 dead.test\n' >"$FT_W/hosts"
if omg_linux && ft_there python3 && ft_there unshare && unshare -rm mount --bind "$FT_W/hosts" /etc/hosts 2>/dev/null; then
    ft_build dial
    if ft_start "$FT_W/deaf.log" python3 tests/fetch/deaf.py 21009 127.0.0.2 127.0.0.3; then
        ft_dial() { unshare -rm sh -c 'mount --bind "$0" /etc/hosts && exec "$@"' "$FT_W/hosts" "$FT_W/dial" "$@" 2>&1; }
        assert_eq "an address that says nothing costs 300 ms when the name has another one" "127.0.0.1:21009" "$(ft_dial two.test 21009 20000 290 5000)"
        assert_eq "when none says anything it takes as long as was allowed" "NetError.Timeout: cannot connect to dead.test:21009: no answer in time" "$(ft_dial dead.test 21009 1200 1190 8000)"
        assert_eq "one address gets all of the time" "NetError.Timeout: cannot connect to 127.0.0.2:21009: no answer in time" "$(ft_dial 127.0.0.2 21009 700 690 7000)"
    fi
    ft_stop
else
    echo "  (addresses that say nothing: skipped, no python3 or no way to have names of our own)"
fi

section "The client without a network (std/fetch)"
ft_build client
ft_same "requests, answers, redirects, connections, cookies, proxies, mistakes" tests/fetch/client.expected "$FT_W/client" "$FT_W/own"
ft_same "the same, interpreted" tests/fetch/client.expected "$OMG_NATIVE" --vm tests/fetch/client.omg "$FT_W/own"
if ft_there node; then
    "$OMG_NATIVE" --emit-js tests/fetch/client.omg "$FT_W/client.js" >/dev/null 2>&1
    ft_same "the same, in JavaScript" tests/fetch/client.expected node "$FT_W/client.js" "$FT_W/own"
fi
ft_build noise
assert_eq "20000 answers with damage in them give an answer or an error of its own" "strange: 0" "$(within 120 "$FT_W/noise" 5 20000 2>&1 | tail -n 5)"

section "Servers that lie, are slow, or go away"
ft_build lies
if ft_there python3; then
    ft_start "$FT_W/liar.log" python3 tests/fetch/liar.py 21002 &&
        ft_same "answers that are cut, endless, late or early, and connections that end" tests/fetch/lies.expected "$FT_W/lies" http://127.0.0.1:21002
    ft_stop
else
    echo "  (skipped: python3 not installed)"
fi

section "Other people's servers"
ft_build servers
if ft_there node; then
    if ft_start "$FT_W/node.log" node tests/fetch/server.js 21003; then
        # Node learned zstd in 22.15.
        if node -e 'process.exit(require("zlib").zstdCompressSync ? 0 : 1)'; then cp tests/fetch/servers.expected "$FT_W/node.want"; else grep -v '^\["zstd",' tests/fetch/servers.expected >"$FT_W/node.want"; fi
        ft_same "Node's: chunks, packed answers, bodies, redirects, cookies, one connection" "$FT_W/node.want" "$FT_W/servers" http://127.0.0.1:21003 "$FT_W/files"
    fi
else
    echo "  (Node's: skipped, not installed)"
fi
if ft_there go; then
    if (cd "$FT_W" && cp "$REPO_ROOT/tests/fetch/server.go" . && go build -o go-server server.go) >"$FT_W/go.log" 2>&1; then
        grep -v '^\["zstd",' tests/fetch/servers.expected >"$FT_W/go.want"
        ft_start "$FT_W/go.log" "$FT_W/go-server" 21004 &&
            ft_same "Go's: the same" "$FT_W/go.want" "$FT_W/servers" http://127.0.0.1:21004 "$FT_W/files"
    else
        echo "  (Go's: skipped, it does not build here)"
    fi
else
    echo "  (Go's: skipped, not installed)"
fi

section "Proxies"
ft_build proxies
if ft_there node && ft_there python3; then
    if ft_start "$FT_W/open.log" python3 tests/fetch/proxy.py 21005 && ft_start "$FT_W/closed.log" python3 tests/fetch/proxy.py 21006 me:se:cret; then
        FT_ARGS="127.0.0.1:21003 127.0.0.1:21005 127.0.0.1:21006"
        assert_eq "by the environment, by name, none, and one with a password" "hello
hello
hello
407
hello
3
[\"NetError.Tls\",\"NetError\"]
[-1,true]
[\"NetError\",\"NetError.Refused\"]" "$(http_proxy=http://127.0.0.1:21005 https_proxy=127.0.0.1:21005 within 60 "$FT_W/proxies" $FT_ARGS 2>&1 | tr -d '\r')"
        assert_eq "what the first one was asked" "ready
GET http://127.0.0.1:21003/hello?environment HTTP/1.1 | nobody
GET http://127.0.0.1:21003/hello?named HTTP/1.1 | nobody
CONNECT 127.0.0.1:9 HTTP/1.1 | nobody" "$(tr -d '\r' < "$FT_W/open.log")"
        assert_eq "what the one with a password was asked" "ready
GET http://127.0.0.1:21003/hello?denied HTTP/1.1 | nobody
GET http://127.0.0.1:21003/hello?let-in HTTP/1.1 | Basic bWU6c2U6Y3JldA==
POST http://127.0.0.1:21003/echo?posted HTTP/1.1 | Basic bWU6c2U6Y3JldA==
CONNECT 127.0.0.1:21003 HTTP/1.1 | Basic bWU6c2U6Y3JldA==
CONNECT 127.0.0.1:21003 HTTP/1.1 | Basic bWU6d3Jvbmc=
CONNECT 127.0.0.1:21003 HTTP/1.1 | Basic bWU6d3Jvbmc=" "$(tr -d '\r' < "$FT_W/closed.log")"
        for FT_NOT in '*' 127.0.0.1 'example.org, 127.0.0.0/8' '10.0.0.1 127.0.0.1:21003'; do
            assert_eq "no proxy for no_proxy='$FT_NOT'" "hello" "$(no_proxy="$FT_NOT" http_proxy=http://127.0.0.1:9 within 60 "$FT_W/proxies" $FT_ARGS 2>&1 | head -n 1 | tr -d '\r')"
        done
    fi
else
    echo "  (skipped: node or python3 not installed)"
fi
ft_stop

section "Files from Python's server"
if ft_there python3; then
    head -c 3000000 "$OMG_NATIVE" >"$FT_W/www/big"
    printf 'caf\303\251\n' >"$FT_W/www/a b.txt"
    build_for_test tests/fetch/files.omg "$FT_W/files-test" >/dev/null 2>&1 || fail "tests/fetch/files.omg builds"
    python3 -u -m http.server 21001 --bind 127.0.0.1 --directory "$FT_W/www" >"$FT_W/python.log" 2>&1 &
    FT_PIDS="$FT_PIDS $!"
    FT_TRIES=0
    until (exec 3<>/dev/tcp/127.0.0.1/21001) 2>/dev/null || [ $FT_TRIES -ge 100 ]; do sleep 0.1; FT_TRIES=$((FT_TRIES + 1)); done
    assert_eq "read, saved, and one that is not there" "café
3000000
NetError.Http
false" "$(within 60 "$FT_W/files-test" http://127.0.0.1:21001 "$FT_W/files" 2>&1 | tr -d '\r')"
    assert_eq "what was saved is what was there" "" "$(cmp "$FT_W/www/big" "$FT_W/files/big" 2>&1)"
else
    echo "  (skipped: python3 not installed)"
fi
ft_stop
