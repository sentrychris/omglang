#!/bin/bash
# The debugger, tools/debugger (tests/debugger/README.md), with both of its engines:
# machine code, held with ptrace on Linux on x86-64, and the bytecode interpreter
# (`--vm`), which is the only one everywhere else.
#
#   command    what to do as arguments
#   cases      conversations with it that are written down, word for word
#   session    a program that runs is stopped, changed, taken hold of
#   dap        what an editor says, also at random
#   window     a program with a window, on the window server without a screen
#   random     programs made at random: at every statement the debugger has to
#              be where the program itself says it is, with the same values
#   inside     what the interpreter has to do itself: programs that wait, read,
#              know of signals
#   same0-3    the conformance programs do the same with the debugger as without

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DB="$TMPDIR_TEST/debugger"

# db_run <what it is> <command> ...: in a folder of its own, $DB_D.
db_run() {
    local what="$1"
    shift
    if "$@" > "$DB_D.out" 2>&1; then
        pass "$what"
    else
        fail "$what" "$(grep -v '^PASS' "$DB_D.out" | tail -n 40 | cut -c1-500)"
    fi
}

db_build() {
    local from="tests/debugger/$1.omg" build=build_for_test
    case "$1" in
        omg-debug) from=tools/debugger/debug.omg ;;
        omg-trace) from=tools/debugger/raw/trace.omg build="$OMG_NATIVE --build --raw" ;;
        server) from=tools/desktop/server/server.omg ;;
    esac
    if $build "$from" "$DB/bin/$1" > "$DB/$1.log" 2>&1; then
        pass "$1 builds"
    else
        fail "$1 builds" "$(cat "$DB/$1.log")"
    fi
}

# db_part vm-NAME or native-NAME
db_part() {
    local name="${1#*-}" vm="" how="machine code" files told
    [ "${1%%-*}" = native ] || { vm=--vm; how="the interpreter"; }
    DB_D="$DB/$1"
    mkdir -p "$DB_D"
    case "$name" in
        command)
            printf ';;;omg\nalloc x := 41\nemit x + 1\n' > "$DB_D/first.omg"
            assert_eq "$how: the command, with what to do as arguments" "<top-level>, first.omg:2
=>     2  alloc x := 41
x is not set yet
=>     3  emit x + 1
41
42
The program has ended." "$("$DB/bin/omg-debug" $vm -c "x" -c next -c "x" -c go "$DB_D/first.omg" 2>&1 < /dev/null | tr -d '\r' | sed "s|$DB_D/||g")"
            printf ';;;omg\nproc twice(n) {\n    alloc all := n * 2\n    return all\n}\n' > "$DB_D/part.omg"
            printf ';;;omg\nimport "part.omg" as part\nalloc x := part.twice(4)\nemit x\n' > "$DB_D/whole.omg"
            assert_eq "$how: a line without a file is one of the program, not of what it imports" "1: whole.omg:4
<top-level>, whole.omg:3
=>     3  alloc x := part.twice(4)" "$(cd "$DB_D" && "$DB/bin/omg-debug" $vm -b 4 whole.omg 2>&1 < /dev/null | tr -d '\r' | sed "s|$DB_D/||g")"
            ;;
        cases)
            # `others` starts programs of Unix.
            files=$(ls tests/debugger/cases/*.txt)
            [ -z "$OMG_WINDOWS" ] || files=$(grep -v /others <<< "$files")
            db_run "$how: what was written down comes again" "$DB/bin/cases_test" $vm "$DB/bin/omg-debug" "$DB_D" $files
            ;;
        session) db_run "$how: programs that run: stopped, changed, taken hold of, faults" "$DB/bin/session_test" $vm "$DB/bin/omg-debug" "$DB_D" ;;
        dap) db_run "$how: an editor, and thirty that ask at random" "$DB/bin/dap_test" $vm "$DB/bin/omg-debug" "$DB_D" 1 30 ;;
        # Every statement of these programs is stopped at, some tens of thousands.
        random) db_run "$how: ten programs made at random" "$DB/bin/random_test" $vm "$DB/bin/omg-debug" "$DB_D" 1 10 ;;
        inside) db_run "$how: programs that read, wait and know of signals" "$DB/bin/inside_test" "$DB/bin/omg-debug" "$DB_D" ;;
        same*)
            corpus_place "$DB_D"
            cp -r std "$DB_D/"               # some import ../../std/list.omg
            # Without those that take seconds.
            files=$(ls tests/conformance/*.omg | grep -v '/\(deep_values\|bytes_shared\|stdlib_long\|stdlib_time\|int_edges\|large_lists\)\.omg' | awk "NR % 4 == ${name#same}")
            db_run "$how: $(wc -w <<< "$files" | tr -d ' ') programs do the same as without the debugger" "$DB/bin/inside_test" "$DB/bin/omg-debug" "$DB_D" $files
            ;;
        window)
            # The calculator: stopped while somebody types into it.
            printf '#!/bin/sh\nexec "%s" %s -c "break %s:237" -c go -c cps -c where -c "clear all" -c go "%s" < /dev/null > "%s" 2>&1\n' \
                "$DB/bin/omg-debug" "$vm" "$REPO_ROOT/tools/apps/calculator/pages.omg" "$REPO_ROOT/tools/apps/calculator/calculator.omg" "$DB_D/told" > "$DB_D/window.sh"
            chmod +x "$DB_D/window.sh"
            printf '%s\n' "run $DB_D/window.sh" "wait Calculator" "key 7" "until file $DB_D/told Entry.put_in" \
                "key alt+f4" "gone Calculator" "sleep 300" "quit" > "$DB_D/window.script"
            env -u OMG_WINDOW -u XDG_STATE_HOME HOME="$DB_D" XDG_RUNTIME_DIR="$DB_D" \
                "$DB/bin/server" --size 800x700 --script "$DB_D/window.script" > "$DB_D.out" 2>&1
            told=$(cat "$DB_D/told")
            assert_contains "$how: a program with a window stops while somebody types" "Breakpoint 1: Entry.put_in" "$told"
            assert_contains "and shows what was typed" "
[55]
" "$told"
            assert_contains "it goes on to its end" "The program has ended." "$told"
            ;;
    esac
}

section "Debugger (tools/debugger)"

mkdir -p "$DB/bin"
# The programs that are debugged are built by `omg`.
PATH="$(in_path "$(dirname "$OMG_NATIVE")"):$PATH"
export PATH
DB_PARTS=(vm-dap vm-random vm-session vm-inside vm-same0 vm-same1 vm-same2 vm-same3 vm-cases vm-command)
DB_BUILD=(omg-debug dap_test cases_test session_test random_test inside_test)
if omg_linux && [ "$(omg_default_target)" = linux-x64 ]; then
    DB_BUILD=(server "${DB_BUILD[@]}" omg-trace)
    DB_PARTS=(native-random "${DB_PARTS[@]:0:3}" native-dap native-session native-cases vm-window native-window "${DB_PARTS[@]:3}" native-command)
fi
side_by_side db_build "${DB_BUILD[@]}"
[ "$FAIL_COUNT" = 0 ] || end_suite
if [ "${DB_BUILD[0]}" = server ]; then
    printf ';;;omg\nemit 1\n' > "$DB/first.omg"
    if [[ "$("$DB/bin/omg-debug" -c go "$DB/first.omg" 2>&1 < /dev/null)" == *"the system does not let this user"* ]]; then
        echo "  (without machine code: no program may hold another one here)"
        DB_PARTS=($(printf '%s\n' "${DB_PARTS[@]}" | grep -v '^native-'))
    fi
fi
side_by_side db_part "${DB_PARTS[@]}"
[ -z "${OMG_TEST_TIMES:-}" ] || show_times "part" "$SIDE_TIMES"
