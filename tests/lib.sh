# Shared test helpers. Sourced by every tests/*.sh file.
# Defines assertion primitives, output capture, and pass/fail tracking.
# Tests call `pass` / `fail` directly; the runner aggregates counts.

# Colour codes (only when running on a tty, or for the parts of a run
# that `side_by_side` below shows on one).
if [ -t 1 ] || [ -n "${TEST_COLOUR:-}" ]; then
    TEST_COLOUR=1
    RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'; NC='\033[0m'
else
    RED=''; GREEN=''; YELLOW=''; NC=''
fi

# Counters & failure log live in env vars so subshells can update them.
TEST_COUNT=${TEST_COUNT:-0}
PASS_COUNT=${PASS_COUNT:-0}
FAIL_COUNT=${FAIL_COUNT:-0}
FAILED_TESTS=${FAILED_TESTS:-}

# Repo root, derived from this file's location. Sourcing tests call
# the toolchain as $OMG_NATIVE, which can be set from the environment
# to test one that lives somewhere else.
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
OMG_NATIVE="${OMG_NATIVE:-$REPO_ROOT/bin/omg}"

# Non-empty on a Windows host (Git Bash), where a few tests have to
# allow for the way Windows spells the path of a running program.
case "$(uname -s 2>/dev/null)" in
    MINGW*|MSYS*) OMG_WINDOWS=1 ;;
    *) OMG_WINDOWS="${OMG_WINDOWS:-}" ;;
esac

# Programs with windows speak the language of whoever starts them; the
# tests read English.
export OMG_LANGUAGE=en

# Per-suite tempdir. Cleaned up by the runner; tests just write into it.
TMPDIR_TEST="${TMPDIR_TEST:-/tmp/omg-tests-$$}"
mkdir -p "$TMPDIR_TEST"

# Git Bash rewrites a POSIX-looking argument ("/tmp/x.omg") into a
# Windows path before a native program sees it, so a program that
# prints its own arguments would not print what the test typed. Use
# the "C:/dir/file" spelling throughout: it is valid in the shell and
# in Windows, and is passed through unchanged.
if [ -n "$OMG_WINDOWS" ] && command -v cygpath >/dev/null 2>&1; then
    REPO_ROOT=$(cygpath -m "$REPO_ROOT")
    # GitHub's is under "RUNNER~1", which programs print as "runneradmin".
    TMPDIR_TEST=$(cygpath -m -l "$TMPDIR_TEST")
    case "$OMG_NATIVE" in /*) OMG_NATIVE=$(cygpath -m "$OMG_NATIVE") ;; esac
fi

# A folder as PATH needs it: "D:/a/b" would be cut at its colon by the shell on Windows.
in_path() { if [ -n "$OMG_WINDOWS" ] && command -v cygpath >/dev/null 2>&1; then cygpath -u "$1"; else echo "$1"; fi; }
# The files are omg.exe on Windows. (bin/omg exists there
# too: it is the Linux binary, which is checked in beside omg.exe.)
if [ -n "$OMG_WINDOWS" ]; then
    [ -f "$OMG_NATIVE.exe" ] && OMG_NATIVE="$OMG_NATIVE.exe"
fi

# corpus_place DIR: a directory to start the language's tests in. Some of them
# write to tests/conformance/tmp, seen from where they are started, and two
# suites that run them there at the same time take each other's files away.
corpus_place() {
    mkdir -p "$1/tests" && cp -r "$REPO_ROOT/tests/conformance" "$1/tests/"
}

# What `omg --build` writes when no --target is given: linux-x64,
# linux-arm64, windows-x64, windows-arm64, macos-arm64 or macos-x64 where omg writes
# machine code itself, c where it goes through a C compiler (other systems, and any omg
# that was itself built through C). Its help text says which.
omg_default_target() {
    "$OMG_NATIVE" --help 2>/dev/null | sed -n 's/.*(default here: \(.*\)).*/\1/p' | tr -d '\r'
}

# Does omg write machine code for this Linux?
omg_linux() {
    case "$(omg_default_target)" in
        linux-*) return 0 ;;
        *) return 1 ;;
    esac
}

# desktop_log <log>: what the programs of a desktop have written, without
# the farewell of its shell, which notices at some time that the window server
# has ended. That line is written in two pieces, first the text and then its
# end, and what another program writes in between is a line of its own.
desktop_log() {
    sed -e '/^DISPLAY=/d' -e '/^omg-shell: the window server is gone$/d' \
        -e '/^omg-shell: the window server is gone/{' -e 's/^omg-shell: the window server is gone//' \
        -e ':on' -e 'n' -e '/./b on' -e 'd' -e '}' "$1"
}

# The C compiler `omg --build --target c` would find, or nothing.
omg_c_compiler() {
    local c
    if [ -n "$OMG_WINDOWS" ]; then
        for c in gcc clang cc; do
            command -v "$c" >/dev/null 2>&1 && { echo "$c"; return; }
        done
    else
        command -v cc >/dev/null 2>&1 && echo cc
    fi
}

# What the C compiler is told where a test asks what a program does and not how fast.
QUICK_C_FLAGS="-O0 -include ${OMG_QUICK_H:-$REPO_ROOT/tests/quick.h}"
case "${QUICK_C_FLAGS#-O0 -include }" in *[[:space:]]*) QUICK_C_FLAGS="-O0" ;; esac       # CFLAGS has no quotes

# `build_for_test <in.omg> <out>`: a large test program as an executable.
# Where omg builds through C it asks for the best code there is, which
# takes the C compiler minutes for a program with a window and all that
# is under it. A test runs once, so it does without. The program is then
# ten times slower: $QUICK is "--quick" there, for tests that can do less.
QUICK=""
[ "$(omg_default_target)" = c ] && QUICK="--quick"
build_for_test() {
    if [ "$(omg_default_target)" != c ]; then
        "$OMG_NATIVE" --build "$1" "$2"
        return
    fi
    "$OMG_NATIVE" --emit-c "$1" "$2.c" && "$(omg_c_compiler)" $QUICK_C_FLAGS -w "$2.c" -o "$2" -lm -ldl
}

# The first four bytes of a file, in hex: 7f454c46 for ELF, 4d5a.... for
# a Windows executable.
file_magic() {
    od -An -tx1 -N4 "$1" 2>/dev/null | tr -d ' \n'
}

# `is_executable <path>`: true if <path>, or <path>.exe, can be run.
is_executable() {
    [ -x "$1" ] || [ -x "$1.exe" ]
}

# How long it was since the check before, where that is long: whoever wants a suite to be
# faster sees where its time goes, also on a computer that is not here. OMG_TEST_LONG=2
# shows those of two seconds, too.
CHECK_AT=$SECONDS
check_took() {
    CHECK_TOOK=""
    [ $((SECONDS - CHECK_AT)) -lt "${OMG_TEST_LONG:-20}" ] || CHECK_TOOK=" ($((SECONDS - CHECK_AT)) s)"
    CHECK_AT=$SECONDS
}

# `pass` and `fail` update the running counts. Tests should call these
# rather than printing pass/fail themselves.
pass() {
    PASS_COUNT=$((PASS_COUNT+1))
    TEST_COUNT=$((TEST_COUNT+1))
    check_took
    echo -e "  ${GREEN}✓${NC} $1$CHECK_TOOK"
}

fail() {
    FAIL_COUNT=$((FAIL_COUNT+1))
    TEST_COUNT=$((TEST_COUNT+1))
    FAILED_TESTS="$FAILED_TESTS\n  - $1"
    check_took
    echo -e "  ${RED}✗${NC} $1$CHECK_TOOK"
    if [ -n "${2:-}" ]; then
        echo -e "      ${YELLOW}$2${NC}"
    fi
    # Under GitHub Actions, also raise an annotation so the failing test
    # (and the first lines of its detail) shows up on the run summary
    # without digging through the log.
    if [ -n "${GITHUB_ACTIONS:-}" ]; then
        local detail
        detail=$(printf '%s' "${2:-}" | head -n 12 | tr '\n' '|')
        echo "::error title=test failed: $1::$detail"
    fi
}

# Pretty section header.
section() {
    echo
    echo -e "${YELLOW}== $1 ==${NC}"
}

# `assert_eq <name> <expected> <actual>` — pass if expected == actual.
assert_eq() {
    local name="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        pass "$name"
    else
        fail "$name" "expected: $(printf '%q' "$expected")
      got:      $(printf '%q' "$actual")"
    fi
}

# `kernel_mistakes <log>`: the kernel of OMG OS says when it notices a mistake of its own,
# memory given back twice or a filesystem used without its lock, and goes on. So nothing
# else may show it. Called when a machine has stopped.
kernel_mistakes() {
    ! grep -aq "BUG:" "$1" || fail "the kernel finds no mistake of its own" "$(grep -a -A 1 "BUG:" "$1" | head -n 8)"
}

# whole_lines <file>: the lines of a log that are finished. What a machine writes at this moment
# is left out: a line of which only the first half is there would be taken for all of it.
whole_lines() { { cat "$1"; echo .; } | sed '$d'; }

# `assert_contains <name> <substring> <haystack>` — pass if substring is in haystack.
assert_contains() {
    local name="$1" needle="$2" haystack="$3"
    case "$haystack" in
        *"$needle"*) pass "$name" ;;
        *) fail "$name" "expected to contain: $(printf '%q' "$needle")
      got: $(printf '%q' "$haystack")" ;;
    esac
}

# `said <variable> <command...>`: runs it, and puts what it says into the variable, errors too, without \r
# and without the ends of lines at its end. Its exit code is that of the command. `$(command 2>&1 | tr -d '\r')` starts three
# programs more for that, which take longer than omg does on Windows.
said() {
    local said_text="" said_code
    "${@:2}" > "$TMPDIR_TEST/said" 2>&1
    said_code=$?
    # `read` goes to the first byte 0, which a text cannot have in it: then without them all.
    ! IFS= read -r -d '' said_text < "$TMPDIR_TEST/said" || said_text=$(tr -d '\0' < "$TMPDIR_TEST/said")
    [[ "$said_text" != *$'\r'* ]] || said_text=${said_text//$'\r'/}
    while [[ "$said_text" == *$'\n' ]]; do said_text=${said_text%$'\n'}; done
    printf -v "$1" '%s' "$said_text"
    return $said_code
}

# `assert_exit_code <name> <expected> <command...>` — run command, check
# its exit status.
assert_exit_code() {
    local name="$1" expected="$2"
    shift 2
    "$@" >/dev/null 2>&1
    local actual=$?
    if [ "$actual" = "$expected" ]; then
        pass "$name"
    else
        fail "$name" "exit code expected=$expected actual=$actual"
    fi
}

# `assert_stdout <name> <expected> <command...>` — run command, compare
# its stdout to expected.
assert_stdout() {
    local name="$1" expected="$2"
    shift 2
    local actual
    actual=$("$@" 2>/dev/null)
    assert_eq "$name" "$expected" "$actual"
}

# `assert_combined <name> <expected> <command...>` — like assert_stdout
# but captures stderr too. Useful for error-reporting tests.
assert_combined() {
    local name="$1" expected="$2"
    shift 2
    local actual
    actual=$("$@" 2>&1)
    assert_eq "$name" "$expected" "$actual"
}

# `with_display <function>`: run a function whose programs open windows.
# On Linux they need a display. Xvfb is an X server that draws into
# memory; with it the checks run anywhere, and without it they are
# skipped (the display of whoever runs the tests is left alone).
with_display() {
    case "$(omg_default_target)" in
        windows-*)
            "$1"
            return
            ;;
        linux-*) ;;
        *)
            echo "  (window checks skipped: this omg builds through C, which has no window)"
            return
            ;;
    esac
    if ! command -v Xvfb >/dev/null 2>&1; then
        echo "  (window checks skipped: they need Xvfb, an X server without a screen)"
        return
    fi
    local pid="" n
    for n in 91 92 93 94 95 96 97 98; do
        [ -e "/tmp/.X11-unix/X$n" ] && continue
        # Without -noreset it starts over whenever its last client has left, and drops a
        # program that connects in the milliseconds this takes.
        Xvfb ":$n" -screen 0 640x480x24 -nolisten tcp -noreset >/dev/null 2>&1 &
        pid=$!
        for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
            [ -e "/tmp/.X11-unix/X$n" ] && break
            sleep 0.1
        done
        if [ -e "/tmp/.X11-unix/X$n" ] && kill -0 "$pid" 2>/dev/null; then
            break
        fi
        kill "$pid" 2>/dev/null
        pid=""
    done
    if [ -z "$pid" ]; then
        echo "  (window checks skipped: Xvfb did not start)"
        return
    fi
    local saved_display="${DISPLAY-}" saved_xauthority="${XAUTHORITY-}"
    export DISPLAY=":$n"
    unset XAUTHORITY
    "$1"
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    if [ -n "$saved_display" ]; then export DISPLAY="$saved_display"; else unset DISPLAY; fi
    if [ -n "$saved_xauthority" ]; then export XAUTHORITY="$saved_xauthority"; fi
}

# `assert_program_path <name> <expected> <actual>`: the path a built
# program reports for itself (args[0]). Elsewhere that is exactly the
# path it was started with. Windows hands a program its path in its own
# spelling (backslashes, ".exe", sometimes a different prefix), so
# there only the file name is compared.
assert_program_path() {
    local name="$1" expected="$2" actual="$3"
    if [ -z "$OMG_WINDOWS" ]; then
        assert_eq "$name" "$expected" "$actual"
        return
    fi
    local base
    base=$(basename "$expected")
    case "$actual" in
        *"$base"|*"$base.exe"|*"$base.EXE") pass "$name" ;;
        *) fail "$name" "expected a path ending in: $base (or $base.exe)
      got:      $actual" ;;
    esac
}

# `require_native_toolchain` — bail out early if the native `omg`
# isn't present. Saves time and produces a useful error.
require_native_toolchain() {
    if [ ! -x "$OMG_NATIVE" ]; then
        echo -e "${RED}Native toolchain missing.${NC} Run:"
        echo "  scripts/build.sh"
        exit 2
    fi
}

# `tree_of PID`: a line of `ps` for that process and each one below it.
tree_of() {
    ps -ef 2>/dev/null | awk -v root="$1" '
        $2 ~ /^[0-9]+$/ { parent[$2] = $3; line[$2] = $0; pids[++n] = $2 }
        END {
            for (i = 1; i <= n; i++) {
                p = pids[i]
                for (up = 0; p != root && (p in parent) && up < 100; up++) p = parent[p]
                if (p == root) print line[pids[i]]
            }
        }'
}

# `windows_tree WINPID...`: the same on Windows for one or more of them, by the
# numbers that Windows gives: `number command line`. Cygwin's `ps` does not know what a
# program that is not Cygwin's has started.
windows_tree() {
    powershell -NoProfile -Command \
        'Get-CimInstance Win32_Process | ForEach-Object { "$($_.ProcessId) $($_.ParentProcessId) $([long]$_.CreationDate.Ticks) $($_.CommandLine)" }' \
        2>/dev/null | tr -d '\r' | below "$*"
}

# `below "NUMBER..."`: of lines `number parent born command line`, those of these
# processes and of all that they started. Windows gives the number of a process that
# has ended to a new one, and does not change what others have as their parent. So a
# child is only one that was born after its parent.
below() {
    awk -v roots="$1" '
        BEGIN { split(roots, list, " "); for (i in list) root[list[i]] = 1 }
        $1 ~ /^[0-9]+$/ && $2 ~ /^[0-9]+$/ {
            number = $1; parent[number] = $2; born[number] = $3; pids[++n] = number
            $1 = $2 = $3 = ""; sub(/^ */, ""); line[number] = number " " $0
        }
        END {
            for (i = 1; i <= n; i++) {
                p = pids[i]
                for (up = 0; !(p in root) && up < 100; up++) {
                    if (!(parent[p] in born) || born[parent[p]] > born[p]) break
                    p = parent[p]
                }
                if (p in root) print line[pids[i]]
            }
        }'
}

# `end_tree PID`: say what that process was doing, and end it with all it
# started, on Windows also the programs that are not Cygwin's.
#
# Not with `taskkill /T`, which looks for children by the number of the parent alone.
# It may end whoever was started by an earlier process of that number, such as the
# program that runs a job in CI.
end_tree() {
    local tree pid win roots="" below="" number command
    tree=$(tree_of "$1")
    echo "      still running:"
    printf '%s\n' "$tree" | cut -c1-200 | sed 's/^/        /'
    if [ -n "$OMG_WINDOWS" ]; then
        for pid in "$1" $(printf '%s\n' "$tree" | awk '{ print $2 }'); do
            win=$(cat "/proc/$pid/winpid" 2>/dev/null) && roots="$roots $win"
        done
    fi
    if [ -n "$roots" ]; then
        # shellcheck disable=SC2086
        below=$(windows_tree $roots)
        [ -n "$below" ] || below=$(printf '%s\n' $roots)
        while read -r number command; do
            printf '        %s %s\n' "$number" "$command" | cut -c1-300
            taskkill //F //PID "$number" >/dev/null 2>&1
        done <<< "$below"
    fi
    for pid in "$1" $(printf '%s\n' "$tree" | awk '{ print $2 }'); do
        kill -9 "$pid" 2>/dev/null
    done
}

# stop_program PID...: tell programs in the background to end, and wait until they have. One that
# is still there after 20 seconds is ended by force, and that is a failed test. Not on Windows:
# Git Bash asks a program there to end itself from a thread that it puts into it, and once in many
# runs that thread never gets done. `kill` and `wait` alone then wait for as long as the suite may take.
stop_program() {
    local pid i win
    kill "$@" 2>/dev/null
    for pid in "$@"; do
        for ((i = 0; i < 200; i++)); do
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.1
        done
        if [ "$i" = 200 ]; then
            if [ -n "$OMG_WINDOWS" ]; then
                echo "  (a program that was told to end did not, and was ended by force)"
                win=$(cat "/proc/$pid/winpid" 2>/dev/null) && taskkill //F //PID "$win" >/dev/null 2>&1
            else
                fail "a program ends when it is told to" "$(ps -o args= -p "$pid" 2>/dev/null)"
            fi
            kill -9 "$pid" 2>/dev/null
        fi
        wait "$pid" 2>/dev/null
    done
}

# `within SECONDS COMMAND...`: run a command that has to come to an end.
# One that takes longer is ended, with what it started; the output says
# so, and the exit code is 124. (macOS has no `timeout`.)
within() {
    local limit="$1" pid watch code late
    shift
    "$@" <&0 &
    pid=$!
    (
        i=0
        while [ "$i" -lt "$limit" ]; do
            sleep 1
            kill -0 "$pid" 2>/dev/null || exit 0
            i=$((i+1))
        done
        exec > "$TMPDIR_TEST/within.$pid" 2>/dev/null
        echo "      ended after $limit seconds"
        end_tree "$pid"
    ) >/dev/null 2>&1 &
    watch=$!
    wait "$pid" 2>/dev/null
    code=$?
    late="$TMPDIR_TEST/within.$pid"
    # The file is there before anything is ended.
    [ -e "$late" ] || kill "$watch" 2>/dev/null
    wait "$watch" 2>/dev/null
    if [ -e "$late" ]; then
        cat "$late"
        rm -f "$late"
        code=124
    fi
    return "$code"
}

# How many things `side_by_side` does at once: one for each processor,
# or what OMG_TEST_JOBS says.
test_jobs() {
    local n="${OMG_TEST_JOBS:-}"
    [ -n "$n" ] || n=$(getconf _NPROCESSORS_ONLN 2>/dev/null)
    [ -n "$n" ] || n="${NUMBER_OF_PROCESSORS:-2}"
    [ "$n" -ge 1 ] 2>/dev/null || n=1
    echo "$n"
}

# `side_by_side <function> <item>...`: call the function with each item,
# several at a time. Each call has a subshell, a $TMPDIR_TEST and counts
# of its own; what the calls print is shown in the order of the items,
# and their counts are added to ours. The items must not need each other
# or write to the same files. A call that ends without reporting its
# counts (one that exits, a shell that crashes) is a failed test, and so
# is one that takes longer than OMG_TEST_LIMIT seconds, or in which no check
# got done for OMG_TEST_STILL seconds: it is ended, and what it had printed
# and was doing is shown. A suite that has nothing more to do says `end_suite`.
SIDE_PIDS=""
SIDE_TIMES=""                          # a line for each item: seconds, name
SIDE_REPORT="${SIDE_REPORT:-}"         # suites read this file again
side_by_side() {
    local call="$1" jobs dir worker i item counts tests passed failed
    local limit="${OMG_TEST_LIMIT:-1500}" still="${OMG_TEST_STILL:-900}" outer="$SIDE_REPORT"
    local look=$SECONDS told=$SECONDS
    local -a said moved
    # Below another one, this one has to notice first: it knows better what stands still.
    [ -z "$outer" ] || still=$((still * 9 / 10))
    shift
    jobs=$(test_jobs)
    dir=$(mktemp -d "$TMPDIR_TEST/side.XXXXXX")
    chmod 755 "$dir"                    # for a test that goes on as another user
    SIDE_PIDS=""
    worker=0
    while [ "$worker" -lt "$jobs" ] && [ "$worker" -lt $# ]; do
        side_by_side_worker "$call" "$dir" "$@" &
        SIDE_PIDS="$SIDE_PIDS $!"
        worker=$((worker+1))
    done
    i=0
    for item in "$@"; do
        i=$((i+1))
        # A worker that was killed leaves its item unfinished for good.
        until [ -e "$dir/$i/done" ]; do
            kill -0 $SIDE_PIDS 2>/dev/null || break
            [ $((SECONDS - look)) -lt 1 ] || side_watch "$@"
            sleep 0.1
        done
        cat "$dir/$i/out" 2>/dev/null
        [ ! -s "$dir/$i/seconds" ] || SIDE_TIMES="$SIDE_TIMES$(cat "$dir/$i/seconds") $(basename "$item")
"
        if [ -s "$dir/$i/counts" ]; then
            read -r tests passed failed < "$dir/$i/counts"
            TEST_COUNT=$((TEST_COUNT+tests))
            PASS_COUNT=$((PASS_COUNT+passed))
            FAIL_COUNT=$((FAIL_COUNT+failed))
            FAILED_TESTS="$FAILED_TESTS$(cat "$dir/$i/failed")"
        elif [ -e "$dir/$i/late" ]; then
            fail "$(basename "$item") was ended after $(cat "$dir/$i/why")" "$(cat "$dir/$i/late")"
        else
            fail "$(basename "$item") stopped before its end"
        fi
    done
    wait $SIDE_PIDS
    SIDE_PIDS="" CHECK_AT=$SECONDS
    rm -rf "$dir"
}

# side_watch <item>...: looks at all that are at work, for the `side_by_side` that calls it, and
# ends one that has taken too long or stands still. What a suite prints is shown only when it is done, so
# every five minutes this says which ones are at work: when the whole run is stopped from outside, that is all
# that is left of it.
side_watch() {
    local n=0 item size began why names=""
    # Each look starts a few programs, which is slow on Windows.
    look=$((SECONDS + (still < 60 || limit < 60 ? 0 : 14)))
    for item in "$@"; do
        n=$((n+1))
        { [ -s "$dir/$n/pid" ] && [ ! -e "$dir/$n/done" ] && [ ! -e "$dir/$n/late" ]; } || continue
        names="$names, $(basename "$item")"
        read -r began < "$dir/$n/started"
        size=$(cat "$dir/$n/out" "$dir/$n/alive" 2>/dev/null | wc -c)
        if [ "$size" != "${said[n]:-}" ]; then
            said[n]=$size moved[n]=$SECONDS
            [ -z "$outer" ] || echo >> "$outer/alive"
        fi
        if [ $((SECONDS - began)) -ge "$limit" ]; then why="$limit seconds"
        elif [ $((SECONDS - moved[n])) -ge "$still" ]; then why="$still seconds without a check"
        else continue; fi
        echo "$why" > "$dir/$n/why"
        end_tree "$(cat "$dir/$n/pid")" > "$dir/$n/late"
    done
    if [ -z "$outer" ] && [ $((SECONDS - told)) -ge "${OMG_TEST_TELL:-300}" ]; then
        told=$SECONDS
        echo "  (at work after $((SECONDS / 60)) minutes: ${names#, })"
    fi
}

# wait_for_one: until one of the programs in the background may have ended. The bash of
# macOS is from 2007 and cannot wait for just one: it looks again a tenth of a second later.
if ( : & wait -n ) 2> /dev/null; then
    wait_for_one() { wait -n; }
else
    wait_for_one() { sleep 0.1; }
fi

# show_times <what> <lines>: which of them took longest, from lines "seconds name".
show_times() {
    echo
    echo "Seconds each $1 took, the longest first:"
    printf '%s' "$2" | sort -rn | head -n 15 | sed 's/^/  /'
}

# seconds_of <prefix> <name>...: "seconds name" for each, by tests/seconds.txt, those that
# take longest first. One that is not in there counts as ten seconds. <prefix> can stand
# before the names there, and so can the system for what takes another time on it: windows/
# or macos/. OMG_TEST_SYSTEM asks for another system than this one: Darwin, Windows or Linux.
seconds_of() {
    local prefix="$1" system="none/"
    shift
    case "${OMG_TEST_SYSTEM:-$(uname -s)}" in Darwin) system="macos/" ;; MINGW* | MSYS* | CYGWIN* | Windows) system="windows/" ;; esac
    printf '%s\n' "$@" | awk -v prefix="$prefix" -v system_="$system" '
        FILENAME != "-" { if ($0 !~ /^#/ && NF >= 2) takes[$2] = $1; next }
        NF { print ((prefix $0 in takes) ? takes[prefix $0] : (system_ $0 in takes) ? takes[system_ $0] : ($0 in takes) ? takes[$0] : 10), $0 }
    ' "$TESTS_DIR/seconds.txt" - | sort -s -k 1,1nr
}

# longest_first <prefix> <name>...: the names. What takes long does not start last then.
longest_first() { seconds_of "$@" | cut -d ' ' -f 2; }

# part_of <k>/<n> <prefix> <name>...: which of the names the k-th of n computers does, a
# line for each, the longest first. Each name goes to exactly one of them: to whoever has
# the least to do when its turn comes.
part_of() {
    local part="$1"
    shift
    seconds_of "$@" | awk -v part="${part%/*}" -v of="${part#*/}" '
        {
            to = 1
            for (k = 2; k <= of; k++) if (sum[k] + 0 < sum[to] + 0) to = k
            sum[to] += $1
            if (to == part) print $2
        }'
}

# keep_logs <directory> <name>: with OMG_TEST_LOGS=<where>, copy the logs that
# something that failed wrote in <directory>, and pictures of screens, to <where>/<name>, before they are
# deleted with everything else. CI hands them out.
keep_logs() {
    local log
    [ -n "${OMG_TEST_LOGS:-}" ] || return 0
    find "$1" \( -name '*.log' -o -name '*.out' -o -name '*.ppm' \) -type f -size +0 -size -20480 2>/dev/null | while IFS= read -r log; do
        mkdir -p "$OMG_TEST_LOGS/$2" && cp "$log" "$OMG_TEST_LOGS/$2/"
    done
}

# Takes the items nobody has taken yet, one after the other. The claim is
# a file that must not exist before: with -C the shell itself creates it,
# in one step, so only one worker can. (`mkdir` will not do. The one in
# Ubuntu 26.04 now and then tells two callers at once that they made the
# directory.)
side_by_side_worker() {
    local call="$1" dir="$2" i=0 item
    shift 2
    for item in "$@"; do
        i=$((i+1))
        (set -C; : > "$dir/$i.taken") 2>/dev/null || continue
        mkdir "$dir/$i"
        (
            # From bash 5.3 on, what runs in the background ignores Ctrl-C,
            # and so would all that it starts.
            trap - INT QUIT
            TEST_COUNT=0 PASS_COUNT=0 FAIL_COUNT=0 FAILED_TESTS="" CHECK_AT=$SECONDS
            TMPDIR_TEST="$dir/$i/tmp"
            SIDE_REPORT="$dir/$i"
            mkdir "$TMPDIR_TEST"
            "$call" "$item"
            side_report
        ) > "$dir/$i/out" 2>&1 < /dev/null &
        echo "$SECONDS" > "$dir/$i/started"
        echo "$!" > "$dir/$i/pid"
        wait "$!" 2>/dev/null
        case "$(cat "$dir/$i/counts" 2>/dev/null)" in
            *" 0") ;;
            *) keep_logs "$dir/$i/tmp" "$(basename "$item")" ;;
        esac
        rm -rf "$dir/$i/tmp"
        echo $((SECONDS - $(cat "$dir/$i/started"))) > "$dir/$i/seconds"
        : > "$dir/$i/done"
        [ -z "$outer" ] || echo >> "$outer/alive"
    done
}

side_report() {
    printf '%s' "$FAILED_TESTS" > "$SIDE_REPORT/failed"
    echo "$TEST_COUNT $PASS_COUNT $FAIL_COUNT" > "$SIDE_REPORT/counts"
}

# own_mistakes <suite>: a line of a suite that bash could not run tested nothing, and bash only says so and goes on:
# "tests/types.sh: line 41: wait: -n: invalid option". Seen where `side_by_side` keeps what the suite prints.
own_mistakes() {
    local lines
    [ -n "$SIDE_REPORT" ] || return 0
    lines=$(grep -aE '^[^ ]*tests/[a-zA-Z0-9_/-]+\.sh: line [0-9]+: .*(command not found|No such file or directory|syntax error.*|invalid option|not a valid identifier|integer expression expected|unary operator expected|too many arguments|bad substitution|ambiguous redirect)$' \
        "$SIDE_REPORT/out" | tr -d '\r' | sort | uniq -c | head -n 5)
    [ -z "$lines" ] || fail "bash can run each line of $1" "$lines"
}

# The rest of a suite is not run: this system cannot, or a test has failed
# that all the others need. What was counted until now counts. Works from
# inside of functions, not from inside of $(...).
end_suite() {
    if [ -n "$SIDE_REPORT" ]; then
        side_report
        exit 0
    fi
    finish_tests
}

# What tests/run.sh says at the end.
finish_tests() {
    FINISHED=1
    local seconds=$(($(date +%s) - START))
    echo
    echo "================================================"
    if [ "$FAIL_COUNT" = 0 ]; then
        echo -e "${GREEN}All $TEST_COUNT tests passed${NC} (in ${seconds}s)"
        exit 0
    fi
    echo -e "${RED}$FAIL_COUNT of $TEST_COUNT tests failed${NC} (in ${seconds}s)"
    echo -e "Failures:$FAILED_TESTS"
    exit 1
}
