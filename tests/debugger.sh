#!/bin/bash
# The debugger, tools/debugger (tests/debugger/README.md):
#
#   cases      conversations with it that are written down, word for word
#   session    a program that runs is stopped, changed, taken hold of
#   dap        what an editor says, also at random
#   window     a program with a window, on the window server without a screen
#   random     programs made at random: at every statement the debugger has to
#              be where the program itself says it is, with the same values
#
# It holds programs with ptrace, so it needs Linux on x86-64, and a computer
# that lets one program do that to another.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DB="$TMPDIR_TEST/debugger"
# The programs that are debugged are built by `omg`.
export PATH="$REPO_ROOT/bin:$PATH"

# db_build <name> <source> [--raw]
db_build() {
    if "$OMG_NATIVE" --build ${3:-} "$2" "$DB/$1" > "$DB/$1.log" 2>&1; then
        pass "$1 builds"
    else
        fail "$1 builds" "$(cat "$DB/$1.log")"
    fi
}

# db_run <what it is> <file for what it says> <command> ...
db_run() {
    local what="$1" out="$2"
    shift 2
    if "$@" > "$out" 2>&1; then
        pass "$what"
    else
        fail "$what" "$(grep -v '^PASS' "$out" | tail -n 40 | cut -c1-500)"
    fi
}

section "Debugger (tools/debugger)"

if ! omg_linux || [ "$(omg_default_target)" != linux-x64 ]; then
    echo "  (skipped: it holds programs on Linux on x86-64 only)"
else
    mkdir -p "$DB"/{programs,session,dap,random,home}
    db_build omg-trace tools/debugger/raw/trace.omg --raw
    db_build omg-debug tools/debugger/debug.omg
    printf ';;;omg\nalloc x := 41\nemit x + 1\n' > "$DB/first.omg"
    db_first=$("$DB/omg-debug" -c "x" -c next -c "x" -c go "$DB/first.omg" 2>&1 </dev/null)
    if [[ "$db_first" == *"the system does not let this user"* ]]; then
        echo "  (the rest is skipped: no program may hold another one here)"
    else
        assert_eq "the command, with what to do as arguments" "<top-level>, first.omg:2
=>     2  alloc x := 41
x is not set yet
=>     3  emit x + 1
41
42
The program has ended." "$(sed "s|$DB/||g" <<< "$db_first")"

        db_build cases tests/debugger/cases_test.omg
        db_run "what was written down comes again" "$DB/cases.out" \
            "$DB/cases" "$DB/omg-trace" "$DB/programs" tests/debugger/cases/*.txt

        db_build session_test tests/debugger/session_test.omg
        db_run "programs that run: stopped, changed, taken hold of, faults" "$DB/session.out" \
            "$DB/session_test" "$DB/omg-trace" "$DB/session"

        db_build dap_test tests/debugger/dap_test.omg
        db_run "an editor, and thirty that ask at random" "$DB/dap.out" \
            "$DB/dap_test" "$DB/omg-debug" "$DB/dap" 1 30

        # Every statement of these programs is stopped at, some tens of thousands.
        db_build random_test tests/debugger/random_test.omg
        db_run "ten programs made at random" "$DB/random.out" \
            "$DB/random_test" "$DB/omg-trace" "$DB/random" 1 10

        # The calculator: stopped while somebody types into it.
        db_build server tools/desktop/server/server.omg
        cat > "$DB/window.sh" <<END
#!/bin/sh
exec "$DB/omg-debug" -c "break $REPO_ROOT/tools/apps/calculator/pages.omg:237" -c go -c cps -c where \
    -c "clear all" -c go "$REPO_ROOT/tools/apps/calculator/calculator.omg" </dev/null
END
        chmod +x "$DB/window.sh"
        printf '%s\n' "run $DB/window.sh" "wait Calculator" "key 7" "until file $DB/home/told Entry.put_in" \
            "key alt+f4" "gone Calculator" "sleep 300" "quit" > "$DB/window.script"
        sed -i "s|</dev/null|</dev/null > $DB/home/told 2>\&1|" "$DB/window.sh"
        env -u OMG_WINDOW -u XDG_STATE_HOME HOME="$DB/home" XDG_RUNTIME_DIR="$DB/home" \
            "$DB/server" --size 800x700 --script "$DB/window.script" > "$DB/window.out" 2>&1
        db_told=$(cat "$DB/home/told")
        assert_contains "a program with a window stops while somebody types" "Breakpoint 1: Entry.put_in" "$db_told"
        assert_contains "and shows what was typed" "
[55]
" "$db_told"
        assert_contains "it goes on to its end" "The program has ended." "$db_told"
    fi
fi
