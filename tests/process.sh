#!/bin/bash
# Programs that a program starts and talks to (process_start,
# process_wait, process_stop, std/process), the sockets that are a file on this
# machine, memory that programs have together, programs that give up their rights,
# and tcp_poll with files and pipes. The checks are in
# tests/process/*.omg; here they are run on the VM, as machine code and
# through C. The JavaScript runtime has none of this.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

PROC_W="$TMPDIR_TEST/process"
mkdir -p "$PROC_W"

# `process_check NAME LABEL COMMAND...`: run a test in an empty directory.
# It gets that directory, and the command that starts it once more.
process_check() {
    local name="$1" label="$2" out
    shift 2
    # A short path, because the path of a socket has 107 bytes at most.
    local dir
    dir=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/omgp.XXXXXX")" && pwd -P)
    [ -n "$OMG_WINDOWS" ] && command -v cygpath >/dev/null 2>&1 && dir=$(cygpath -m "$dir")
    # With nothing masked, a file has the permissions its program gave it.
    # Into a file: a child that is left over would hold a pipe open.
    (umask 000; OMG_TEST_SET=yes within 180 "$@" "$dir" "$@") > "$PROC_W/said" 2>&1
    out=$(tr -d '\r' < "$PROC_W/said")
    if [ "$(printf '%s\n' "$out" | tail -n 1)" = "all passed" ]; then
        pass "$name: $(printf '%s\n' "$out" | grep -c '^ok: ') checks ($label)"
    else
        fail "$name ($label)" "after \"$(printf '%s\n' "$out" | grep '^ok: ' | tail -n 1)\":
$(printf '%s\n' "$out" | grep -v '^ok: ')"
    fi
    rm -rf "$dir"
}

process_suite() {
    local name label target what tasks
    section "Programs started by a program, and local sockets (tests/process)"
    for name in process_test exec_test signals_test terminal_test console_test address_test udp_test local_test std_test copies_test workers_test shared_test segments_test confine_test handed_test renew_test; do
        process_check "$name" "VM" "$OMG_NATIVE" --vm "$REPO_ROOT/tests/process/$name.omg"
    done
    for target in "" c; do
        if [ "$target" = c ]; then
            [ "$(omg_default_target)" = c ] && continue
            if [ -z "$(omg_c_compiler)" ]; then
                echo "  (through C: skipped, no C compiler installed)"
                continue
            fi
        fi
        label="${target:+through C}"
        for name in tasks_test process_test exec_test signals_test terminal_test console_test address_test udp_test local_test std_test copies_test workers_test shared_test segments_test confine_test handed_test renew_test; do
            what="$PROC_W/$name$target"
            if ! "$OMG_NATIVE" --build "tests/process/$name.omg" "$what" ${target:+--target $target} >"$PROC_W/log" 2>&1; then
                fail "$name builds (${label:-built})" "$(cat "$PROC_W/log")"
                continue
            fi
            [ -f "$what.exe" ] && what="$what.exe"
            process_check "$name" "${label:-built}" "$what"
        done
    done

    section "Nobody reads the output any longer"
    # A program that writes for ever ends then: by a signal, or on Windows with 1.
    local ends=141
    [ -n "$OMG_WINDOWS" ] && ends=1
    cat > "$PROC_W/forever.omg" <<'EOF'
;;;omg
alloc on := length(args) > 1
if on { signal_action("PIPE", "ignore") }
alloc until := clock_ms() + (on ? 300 : 20000)
loop clock_ms() < until { emit "a line" }
exit(7)
EOF
    for target in vm "" c; do
        [ "$target" = c ] && { [ -z "$(omg_c_compiler)" ] || [ "$(omg_default_target)" = c ]; } && continue
        if [ "$target" = vm ]; then
            label=VM
            set -- "$OMG_NATIVE" --vm "$PROC_W/forever.omg"
        else
            label="${target:+through C}"
            "$OMG_NATIVE" --build "$PROC_W/forever.omg" "$PROC_W/forever$target" ${target:+--target $target} >/dev/null 2>&1
            set -- "$PROC_W/forever$target"
        fi
        assert_eq "a program that writes for ever ends (${label:-built})" "a line $ends" \
            "$( { "$@" 2>/dev/null; echo $? > "$PROC_W/code"; } | head -1 | tr -d '\r') $(cat "$PROC_W/code")"
        [ -n "$OMG_WINDOWS" ] && continue
        # Also where the signal is ignored from the start, as systemd does for services, ...
        assert_eq "... and where the signal is ignored (${label:-built})" "a line $ends" \
            "$( { (trap '' PIPE; exec "$@" 2>/dev/null); echo $? > "$PROC_W/code"; } | head -1) $(cat "$PROC_W/code")"
        # ... but not when the program itself has it ignored.
        assert_eq "... and goes on when it ignores the signal itself (${label:-built})" "a line 7" \
            "$( { (trap '' PIPE; exec "$@" on 2>/dev/null); echo $? > "$PROC_W/code"; } | head -1) $(cat "$PROC_W/code")"
    done

    [ -n "$OMG_WINDOWS" ] && return
    section "fork and the exit codes of other children"
    assert_stdout "a program that forks learns how others ended (VM)" $'9\n8\ntrue\n[[], ["TERM"]]' "$OMG_NATIVE" --vm tests/process/fork_test.omg
    for target in "" c; do
        [ "$target" = c ] && { [ -z "$(omg_c_compiler)" ] || [ "$(omg_default_target)" = c ]; } && continue
        label="${target:+through C}"
        "$OMG_NATIVE" --build tests/process/fork_test.omg "$PROC_W/fork$target" ${target:+--target $target} >/dev/null 2>&1
        assert_stdout "a program that forks learns how others ended (${label:-built})" $'9\n8\ntrue\n[[], ["TERM"]]' "$PROC_W/fork$target"
    done

    section "Four servers that want the same socket file"
    local dir
    for target in "" c; do
        [ "$target" = c ] && { [ -z "$(omg_c_compiler)" ] || [ "$(omg_default_target)" = c ]; } && continue
        label="${target:+through C}"
        "$OMG_NATIVE" --build tests/process/race_test.omg "$PROC_W/race$target" ${target:+--target $target} >/dev/null 2>&1
        dir=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/omgp.XXXXXX")" && pwd -P)
        # Each one that does not get the name has called who has it. Three
        # times 40 calls fit into anybody's queue: with a full one, the
        # program that listens would wait for itself.
        (
            cd "$dir" || exit 1
            for _ in {1..25}; do
                for _ in 1 2 3 4; do "$PROC_W/race$target" name.sock 40 2>&1 & done
                wait
            done
        ) > "$PROC_W/race.txt"
        assert_eq "each one that listens is the one that is reached (${label:-built})" "100 programs, 0 not reached" \
            "$(awk 'NF == 2 { n++; had += $1; lost += $2 } END { print n " programs, " (had > 0 ? lost : "all") " not reached" }' "$PROC_W/race.txt")"
        rm -rf "$dir"
    done

    # On Linux a call to a server whose queue is full waits, but asking for
    # its name must not.
    [ "$(uname)" = Linux ] || return 0
    for target in "" c; do
        [ "$target" = c ] && [ -z "$(omg_c_compiler)" ] && continue
        label="${target:+through C}"
        "$OMG_NATIVE" --build tests/process/busy_test.omg "$PROC_W/busy$target" ${target:+--target $target} >/dev/null 2>&1
        dir=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/omgp.XXXXXX")" && pwd -P)
        assert_eq "a server that does not answer keeps its name (${label:-built})" "in use" \
            "$(within 20 "$PROC_W/busy$target" "$dir/name.sock" 2>&1)"
        rm -rf "$dir"
    done
}
process_suite
