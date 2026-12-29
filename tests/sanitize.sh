#!/bin/bash
# The C runtime (src/runtime/omg_rt.h) under AddressSanitizer and
# UndefinedBehaviorSanitizer: the conformance corpus, the examples and
# some random programs, built through C with both on. A read past the end
# of a block, a use after free or a signed overflow ends the program
# with a report, and that fails the check.
#
# Not part of a plain `tests/run.sh`, because a sanitized build takes
# several seconds a program. Run it with
#
#   tests/run.sh sanitize
#
# after a change to omg_rt.h or native-c.omg; CI does, on Linux. It
# needs a C compiler that has the sanitizers' libraries (gcc on Ubuntu
# does). OMG_SANITIZE_CC chooses another compiler and other flags.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Sanitizers: the C runtime"

export SAN_CC="${OMG_SANITIZE_CC:-cc -O0 -g -w -fsanitize=address,undefined -fno-sanitize-recover=all}"
export SAN_DIR="$TMPDIR_TEST/sanitize"
# How often the runtime looks for values that hold each other: at every
# 50th chance, and then a count that is too small ends the program.
SAN_CC+=" -DOMG_SEARCH_EVERY=50"
export OMG_NATIVE
mkdir -p "$SAN_DIR"

# What a variable of the top level holds when the program ends is not given
# back, and the sanitizer calls it lost where the C compiler has left out the
# variable. So looking for leaks is off; "Regression: ... are freed" has programs
# that would grow.
export ASAN_OPTIONS="${ASAN_OPTIONS:-detect_leaks=0}"
export UBSAN_OPTIONS="${UBSAN_OPTIONS:-print_stacktrace=1}"

SAN_JOBS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)

# san_binary FILE: where the build of FILE goes.
san_binary() { echo "$SAN_DIR/$(echo "$1" | tr '/' '_').bin"; }
export -f san_binary

# san_build FILE: through C, with the sanitizers. A failure leaves its
# log and no binary.
san_build() {
    local bin
    local often=""
    bin=$(san_binary "$1")
    # 500,000 lists in each other: to follow them so often takes hours.
    [ "$(basename "$1")" = deep_values.omg ] && often="-UOMG_SEARCH_EVERY"
    "$OMG_NATIVE" --emit-c "$1" "$bin.c" >"$bin.log" 2>&1 &&
        $SAN_CC $often "$bin.c" -o "$bin" -lm -ldl >>"$bin.log" 2>&1
    rm -f "$bin.c"
}
export -f san_build

# A program that reads past a block when it is given an argument: the
# sanitizers have to be there, and they have to notice.
cat > "$SAN_DIR/probe.c" <<'C'
#include <stdlib.h>
int main(int argc, char **argv) {
    char *p = calloc(4, 1);
    int c = argc > 1 ? p[argc + 3] : 0;
    free(p);
    return c;
}
C
if ! $SAN_CC "$SAN_DIR/probe.c" -o "$SAN_DIR/probe" >/dev/null 2>&1 || ! "$SAN_DIR/probe"; then
    if [ -n "${CI:-}" ]; then
        fail "the C compiler has the sanitizers" "$SAN_CC"
    else
        echo "  (skipped: '$SAN_CC' does not work here)"
    fi
    return 0 2>/dev/null || exit 0
fi

"$SAN_DIR/probe" x >/dev/null 2>"$SAN_DIR/probe.err"
assert_contains "a read past the end of a block is noticed" "heap-buffer-overflow" "$(cat "$SAN_DIR/probe.err")"

# Compiling is nearly all of the work, so do it for everything first and
# on every core.
SAN_EXAMPLES=()
for f in examples/*.omg; do
    case "$(basename "$f")" in
        donut.omg|samurai.omg) ;;           # animations that never end,
        chat.omg) ;;                        # and a server
        ffi_demo.omg|win32_window.omg) ;;   # libraries that may not be here
        *) SAN_EXAMPLES+=("$f") ;;
    esac
done
printf '%s\0' tests/conformance/*.omg tests/conformance/fail/*.omg tests/regression/cycle_memory.omg "${SAN_EXAMPLES[@]}" |
    xargs -0 -n 1 -P "$SAN_JOBS" bash -c 'san_build "$1"' _

CONF_DIR="$SAN_DIR"
source tests/conformance/check.sh

conf_run() {
    local bin
    bin=$(san_binary "$2")
    if [ -x "$bin" ]; then
        "$bin" >"$CONF_DIR/out" 2>"$CONF_DIR/err"
        CONF_RC=$?
    else
        cp "$bin.log" "$CONF_DIR/err"
        CONF_RC=9
    fi
}
conformance_backend sanitized "sanitized"

section "Sanitizers: examples"
source tests/fixtures/examples.sh
# san_run FILE ARGS...: as `omg FILE ARGS...`.
san_run() { "$(san_binary "$1")" "${@:2}"; }
if useful "$SAN_DIR/useful" san_run > "$SAN_DIR/useful.log" 2>&1; then
    pass "$USEFUL (sanitized)"
else
    fail "$USEFUL (sanitized)" "$(head -n 20 "$SAN_DIR/useful.log")"
fi
for f in "${SAN_EXAMPLES[@]}"; do
    case " $USEFUL " in *" $(basename "$f" .omg) "*) continue ;; esac
    conf_run sanitized "$f"
    if [ "$CONF_RC" = 0 ] && "$OMG_NATIVE" "$f" 2>/dev/null | cmp -s - "$CONF_DIR/out"; then
        pass "$(basename "$f" .omg) (sanitized)"
    else
        fail "$(basename "$f" .omg) (sanitized)" "exit code $CONF_RC
$(tail -n 6 "$CONF_DIR/err")"
    fi
done

section "Sanitizers: values that hold each other"
assert_eq "are freed once, and nothing else is" "$(printf '%s\n' tree button counter even_odd lists local_class ring window thrown waited '[]')" \
    "$("$(san_binary tests/regression/cycle_memory.omg)" 200 2>&1)"

section "Sanitizers: random programs"
if "$OMG_NATIVE" --build tests/fuzz/fuzz.omg "$SAN_DIR/fuzz" >"$SAN_DIR/fuzz.log" 2>&1; then
    # Eight to a run, one run for each of four fixed seeds.
    for seed in 2001 2101 2201 2301; do
        (
            "$SAN_DIR/fuzz" programs --seed "$seed" --count 8 --cases 24 --ways c --cc "$SAN_CC" \
                --omg "$OMG_NATIVE" --dir "$SAN_DIR/$seed" >"$SAN_DIR/$seed.log" 2>&1
            echo $? >"$SAN_DIR/$seed.rc"
        ) &
    done
    wait
    for seed in 2001 2101 2201 2301; do
        if [ "$(cat "$SAN_DIR/$seed.rc")" = 0 ]; then
            pass "from seed $seed ($(grep '^programs' "$SAN_DIR/$seed.log"))"
        else
            fail "from seed $seed" "$(head -n 40 "$SAN_DIR/$seed.log")"
        fi
    done
else
    fail "the fuzzer builds" "$(tail -n 5 "$SAN_DIR/fuzz.log")"
fi
