#!/bin/bash
# tests/shell.sh: the command shell (tools/shell).
#
# The answers wanted are not written down: every script also runs in the
# system's own shell, and both must print the same and end with the same
# status. tests/shell/cases.txt holds scripts in which dash and bash
# agree, tests/shell/pipelines.txt pipelines of the programs in
# tools/unix/, and tests/shell/compare.omg makes up more from a seed. Then
# tests/shell/typing.omg types at the shell on a terminal of its own.
#
# This needs Linux and machine code. Elsewhere the shell is only started:
# through C it takes minutes to build.

set -u
source "$(dirname "$0")/lib.sh" 2>/dev/null || source "tests/lib.sh"
require_native_toolchain

SHELL_SRC="$REPO_ROOT/tools/shell/shell.omg"
WORK="$TMPDIR_TEST/shell"
mkdir -p "$WORK/bin" "$WORK/tools" "$WORK/run/bin"

section "Shell: interpreted"

if [ "$(omg_default_target)" = "windows-x64" ]; then
    echo "  (skipped: the shell does not run on Windows)"
    return 0 2>/dev/null || exit 0
fi
# Parts of it run in processes of their own, which must find the program
# again when it is a source file.
assert_stdout "a pipeline, a function in one, and a substitution" $'b\nhi\nx\n1 2' \
    "$OMG_NATIVE" "$SHELL_SRC" -c 'echo hi | { cat; echo b; } | sort; f() { echo "$1"; }; f x | cat; echo $(echo 1; echo 2)'

if [ "$(omg_default_target)" != "linux-x64" ]; then
    echo "  (the rest is not run here: that needs Linux on x86-64)"
    return 0 2>/dev/null || exit 0
fi

for prog in tests/shell/compare.omg tests/shell/typing.omg; do
    "$OMG_NATIVE" --build "$REPO_ROOT/$prog" "$WORK/$(basename "$prog" .omg)" >/dev/null 2>&1 \
        || fail "$(basename "$prog") builds"
done
"$OMG_NATIVE" --build "$SHELL_SRC" "$WORK/bin/shell" >/dev/null 2>&1 || fail "the shell builds"
for tool in grep head hex sort tail uniq wc; do
    "$OMG_NATIVE" --build "$REPO_ROOT/tools/unix/$tool.omg" "$WORK/tools/$tool" >/dev/null 2>&1 \
        || fail "tools/unix/$tool.omg builds"
done
ln -s "$WORK/bin/shell" "$WORK/run/bin/sh"

# The shell to compare with. dash is what most systems call sh; the cases
# are the same in bash.
reference=sh
command -v dash >/dev/null 2>&1 && reference=dash

# same NAME ARGUMENTS...: compare.omg finds no difference.
same() {
    local name="$1" out
    shift
    if out=$("$WORK/compare" "$@" 2>&1); then
        pass "$name (${out##*$'\n'})"
    else
        fail "$name" "$out"
    fi
}

section "Shell: the same as $reference"

same "scripts written by hand" files "$reference" "$WORK/bin/shell" "$WORK/run" "$REPO_ROOT/tests/shell/cases.txt"
OMG_SHELL_PATH="$WORK/tools" same "pipelines of the programs in tools/unix/" \
    files "$reference" "$WORK/bin/shell" "$WORK/run" "$REPO_ROOT/tests/shell/pipelines.txt"
if [ "$reference" = dash ] && command -v bash >/dev/null 2>&1; then
    # More, or others: tests/shell/README.md.
    same "scripts made up" random dash "bash --posix" "$WORK/bin/shell" "$WORK/run" 1 500
else
    echo "  (no scripts made up: that needs dash and bash)"
fi

section "Shell: its own ways"

if typed=$("$OMG_NATIVE" "$REPO_ROOT/tests/shell/past.omg" "$REPO_ROOT/tests/shell/past.txt" 2>&1); then
    pass "what !! and the like stand for ($typed)"
else
    fail "what !! and the like stand for" "$typed"
fi

# What a part of a script is started with can be longer than an
# environment may be. It then goes through a file, which must not stay.
mkdir "$WORK/tmp"
assert_eq "a variable of 2.7 MB in a pipeline" "2688895 400000" \
    "$(TMPDIR="$WORK/tmp" "$WORK/bin/shell" -c 'x=$(seq 1 400000); f() { echo "$x"; }; echo $(f | wc -c) $(f | tail -n 1)' 2>&1)"
assert_eq "leaves no file behind" "" "$(ls -A "$WORK/tmp")"

# As in dash and in bash from 5.3 on. In bash 5.2 $? is that of the last $(...).
assert_eq "\$? in a command is that of the command before" $'0 0 0\n1 1\n0 1\n1 4\nfour' \
    "$("$WORK/bin/shell" -c 'echo $(exit 3) $? "$(exit 4)$?" $((`exit 3`$?)); f() { echo $? $1; }; false; f $(exit 3) 1
        true; echo $? $((`exit 3`$?+1)); false; x=1$(exit 4) y=$?; echo "$y $?"; case $?$(exit 6)$? in 00) echo four;; esac')"
assert_eq "a script cannot trap what it was started to ignore" $'after\ngot' \
    "$(trap '' INT; "$WORK/bin/shell" -c 'trap "echo no" INT; trap "echo got" TERM; kill -INT $$; echo after; kill $$')"

mkdir -p "$WORK/type/bin" "$WORK/type/home" "$WORK/type/work/beta"
ln -s "$WORK/bin/shell" "$WORK/type/bin/shell"
touch "$WORK/type/work/a file" "$WORK/type/work/alpha" "$WORK/type/work/beta/inner"
if typed=$(PATH="$WORK/type/bin:$PATH" "$WORK/typing" "$WORK/type" 2>&1); then
    pass "typing at it, history and completion ($typed)"
else
    fail "typing at it, history and completion" "$typed"
fi
