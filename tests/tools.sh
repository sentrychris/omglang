#!/bin/bash
# The programs in tools/ are the largest OMG programs outside the
# toolchain, so they are run as a test of it: interpreted and as built
# executables.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

# === tools/test-all.omg ===================================================
section "Tools: tools/test-all.omg"

# It runs all 8 command-line tools against sample input and prints a
# summary line, using a cross-platform scratch directory that it cleans up.
want="RESULTS: 8 passed, 0 failed (8 total)"
interp_out=$("$OMG_NATIVE" --vm tools/test-all.omg 2>&1 | tr -d '\r')
assert_contains "every tool passes (interpreted)" "$want" "$interp_out"
"$OMG_NATIVE" --build tools/test-all.omg "$TMPDIR_TEST/test-all" >/dev/null 2>&1
built_out=$("$TMPDIR_TEST/test-all" 2>&1 | tr -d '\r')
assert_contains "every tool passes (built)" "$want" "$built_out"
assert_eq "interpreted and built print the same" "$interp_out" "$built_out"

# === Dev tools on modern syntax ===========================================
section "Tools: dev tools (omg-fmt, omg-bundle, omg-deps)"

# omg-fmt formats Wave 4 syntax idempotently and produces valid OMG.
dev_dir="$TMPDIR_TEST/dev-tools"
mkdir -p "$dev_dir"
"$OMG_NATIVE" tools/dev/omg-fmt.omg tests/conformance/syntax_ergonomics.omg "$dev_dir/fmt1.omg" >/dev/null 2>&1
"$OMG_NATIVE" tools/dev/omg-fmt.omg "$dev_dir/fmt1.omg" "$dev_dir/fmt2.omg" >/dev/null 2>&1
if cmp -s "$dev_dir/fmt1.omg" "$dev_dir/fmt2.omg"; then
    pass "omg-fmt formats syntax_ergonomics.omg idempotently"
else
    fail "omg-fmt formats syntax_ergonomics.omg idempotently"
fi
# What carries on behind an operator is indented, the same as by omg --fmt.
cat > "$dev_dir/lines2.omg" <<'EOT'
;;;omg
proc f(a, b) {
if a > 1 and
# why
b > 2 or # more

"x and" == "x" {
return a +
b *
(a -
b)
} elif a in
[1,
2] {
return "a +"
}
alloc c := a ..=
b
return c
}
emit f(1, 2)
EOT
"$OMG_NATIVE" tools/dev/omg-fmt.omg "$dev_dir/lines2.omg" "$dev_dir/lines1.omg" >/dev/null 2>&1
"$OMG_NATIVE" --fmt "$dev_dir/lines2.omg" >/dev/null 2>&1
if cmp -s "$dev_dir/lines1.omg" "$dev_dir/lines2.omg"; then
    pass "omg-fmt and omg --fmt indent long expressions alike"
else
    fail "omg-fmt and omg --fmt indent long expressions alike" "$(diff "$dev_dir/lines1.omg" "$dev_dir/lines2.omg" | head -20)"
fi
assert_exit_code "omg-fmt output passes --check" 0 "$OMG_NATIVE" --check "$dev_dir/fmt1.omg"

# omg-bundle inlines a module using f-strings, dicts, and hex literals.
cat > "$dev_dir/mod.omg" <<'EOF'
;;;omg
alloc mask := 0xff
alloc meta := {tag: "ok"}
proc describe(n) {
    return f"{meta.tag}:{n & mask}"
}
EOF
cat > "$dev_dir/main.omg" <<'EOF'
;;;omg
import "./mod.omg" as m
emit m.describe(0x12a)
emit f"mask={m.mask}"
EOF
orig_out=$("$OMG_NATIVE" "$dev_dir/main.omg" 2>&1 | tr -d '\r')
"$OMG_NATIVE" tools/dev/omg-bundle.omg "$dev_dir/main.omg" "$dev_dir/bundled.omg" >/dev/null 2>&1
assert_exit_code "omg-bundle output passes --check" 0 "$OMG_NATIVE" --check "$dev_dir/bundled.omg"
bundled_out=$("$OMG_NATIVE" "$dev_dir/bundled.omg" 2>&1 | tr -d '\r')
assert_eq "omg-bundle output matches original" "$orig_out" "$bundled_out"

# omg-deps prints the import tree of examples/import_modules.omg.
deps_out=$("$OMG_NATIVE" tools/dev/omg-deps.omg examples/import_modules.omg 2>&1 | tr -d '\r')
assert_contains "omg-deps lists root file" "examples/import_modules.omg" "$deps_out"
assert_contains "omg-deps lists imported module" "modules/math.omg" "$deps_out"

# === Waiting ==============================================================
section "Tools: who waits goes by a clock that nobody sets"

# time_ms() is the time of day. Somebody sets it, or a server on the network does, and then a
# wait of a second takes an hour or none at all: for that there is clock_ms(). Who counts with
# the time of day because that is meant says why: "# time of day: ...". tests/desktop.sh is
# stricter with the desktop. Not here: git, where all times are dates; the browser and the handheld, which
# are still to be done (G55 in BACKLOG.md); programs that are only started to measure something.
day_waits='time_ms\(\) [-+<>]|[-+<>]=? time_ms\(\)|(until|deadline|since|began|start|started|heard|looked|asked|due|t0) := time_ms\(\)'
assert_eq "nobody waits by the time of day" "" \
    "$(grep -rnE --include='*.omg' "$day_waits" tools | grep -v -e '# time of day: ' -e '^[^:]*:[0-9]*: *#' |
        grep -vE '^tools/(git|browser|rg35xxsp|omggpt|video)/')"

# === The HTTP server answers a request ====================================
# The command-line server, started the way a person would start it.
# tests/http.sh tests the library under it, tools/lib/http.omg, in
# depth.
section "Tools: HTTP server (tools/site/http_server.omg)"

http_check() {
    local label="$1" port="$2"
    shift 2
    mkdir -p "$TMPDIR_TEST/webroot"
    echo "hello from omg" > "$TMPDIR_TEST/webroot/hello.txt"
    "$@" "$TMPDIR_TEST/webroot" "$port" >"$TMPDIR_TEST/http.log" 2>&1 &
    local pid=$! body="" code
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        body=$(curl -s -m 5 "http://127.0.0.1:$port/hello.txt" 2>/dev/null | tr -d '\r')
        [ -n "$body" ] && break
        sleep 1
    done
    if [ "$body" = "hello from omg" ]; then
        pass "serves a static file ($label)"
    else
        fail "serves a static file ($label)" "got: '$body'
$(cat "$TMPDIR_TEST/http.log")"
    fi
    # A second request proves the server survived the first one.
    code=$(curl -s -m 5 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/missing.txt" 2>/dev/null)
    if [ "$code" = "404" ]; then
        pass "answers 404 for a missing file, and is still running ($label)"
    else
        fail "answers 404 for a missing file, and is still running ($label)" "status: '$code'
$(cat "$TMPDIR_TEST/http.log")"
    fi
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
}

if command -v curl >/dev/null 2>&1; then
    http_check "interpreted" 19876 "$OMG_NATIVE" --vm tools/site/http_server.omg
    if "$OMG_NATIVE" --build tools/site/http_server.omg "$TMPDIR_TEST/http_server" >/dev/null 2>&1; then
        http_check "built" 19877 "$TMPDIR_TEST/http_server"
    else
        fail "http_server builds"
    fi
else
    echo "  (skipped: curl not installed)"
fi
