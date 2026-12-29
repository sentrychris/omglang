#!/bin/bash
# The standard library, module by module. tests/library/NAME_test.omg is a program
# that tests std/NAME with std/test, and runs in every way there is:
#
#   run     bin/omg PROGRAM          machine code in memory
#   vm      bin/omg --vm PROGRAM     the interpreter
#   built   bin/omg --build          an executable
#   c       ... --target c           the same through a C compiler
#   js      bin/omg --emit-js        under node
#
# It has to print the same in all of them, and end with 0. A line
#
#   # not on: js vm
#
# at its top leaves ways out that cannot do what the module does, and
# "# needs: python3" programs without which there is nothing to compare with.
# Each runs in an empty folder of its own, with that of its data
# (tests/library/NAME) as the first argument.
#
# tests/library/NAME.sh, where there is one, has checks that need more than that:
# another program to compare with, a server.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

library_cc="$(omg_c_compiler)"
library_libs="-lm -ldl"
[ -z "$OMG_WINDOWS" ] || library_libs="-static -lm -lws2_32"

# library_way WAY PROGRAM OUT: run it that way, in the folder where we are.
library_way() {
    local way="$1" program="$2" data="${2%_test.omg}"
    case "$way" in
        run) "$OMG_NATIVE" "$program" "$data" ;;
        vm) "$OMG_NATIVE" --vm "$program" "$data" ;;
        built) "$OMG_NATIVE" --build "$program" ../built > ../log 2>&1 || { cat ../log; return 9; }
            ../built "$data" ;;
        c) "$OMG_NATIVE" --emit-c "$program" ../c.c > ../log 2>&1 && "$library_cc" ${CFLAGS:--O1} -w ../c.c -I "$REPO_ROOT/bin" -o ../c $library_libs > ../log 2>&1 || { cat ../log; return 9; }
            ../c "$data" ;;
        js) "$OMG_NATIVE" --emit-js "$program" ../p.js > ../log 2>&1 || { cat ../log; return 9; }
            node ../p.js "$data" ;;
    esac
}

library_test() {
    local file="$REPO_ROOT/$1" name not_on needs way code first="" said
    name=$(basename "$1" _test.omg)
    not_on=" $(sed -n '1,20s/^# not on: *//p' "$file" | tr -d '\r') "
    for needs in $(sed -n '1,20s/^# needs: *//p' "$file" | tr -d '\r'); do
        command -v "$needs" >/dev/null 2>&1 || { echo "  ($name skipped: it needs $needs)"; return; }
    done
    for way in run vm built c js; do
        case "$not_on" in *" $way "*) continue ;; esac
        case "$way" in
            c) [ -n "$library_cc" ] || continue
               # Where omg itself builds through C that was it already.
               [ "$(omg_default_target)" != c ] || continue ;;
            js) command -v node >/dev/null 2>&1 || continue ;;
        esac
        mkdir -p "$TMPDIR_TEST/$way/empty"
        (cd "$TMPDIR_TEST/$way/empty" && library_way "$way" "$file" > ../said 2>&1 < /dev/null)
        code=$?
        said=$(tr -d '\r' < "$TMPDIR_TEST/$way/said")
        [ -n "$first" ] || first="$said"
        if [ "$code" != 0 ]; then
            fail "std/$name, $way: ended with $code" "$(printf '%s\n' "$said" | tail -n 12)"
        elif [ "$said" != "$first" ]; then
            fail "std/$name, $way: says something else" "$(diff <(printf '%s\n' "$first") <(printf '%s\n' "$said") | head -n 12)"
        elif ! printf '%s\n' "$said" | grep -q '^PASS \['; then
            fail "std/$name, $way: no test was counted" "$(printf '%s\n' "$said" | tail -n 3)"
        else
            pass "std/$name, $way"
        fi
    done
}

library_more() {
    source "$REPO_ROOT/$1"
}

section "The standard library, in every way to run it"

# LIBRARY="io log" tests/run.sh library runs only those.
library_files=()
for library_file in tests/library/*_test.omg tests/library/*.sh; do
    [ -e "$library_file" ] || continue
    library_name=$(basename "$library_file"); library_name=${library_name%.sh}; library_name=${library_name%_test.omg}
    case " ${LIBRARY:-$library_name} " in *" $library_name "*) library_files+=("$library_file") ;; esac
done
library_one() { case "$1" in *.sh) library_more "$1" ;; *) library_test "$1" ;; esac; }
side_by_side library_one "${library_files[@]}"
