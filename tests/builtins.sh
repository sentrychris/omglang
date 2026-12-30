#!/bin/bash
# Tests for the new process-control & I/O builtins added alongside the
# native toolchain: subprocess, exit, getpid, stdin_readline, print.
# Each builtin is exercised two ways: interpreted (`omg prog.omg`,
# bytecode on the OMG-written VM) and as a built executable, so a
# divergence between the two surfaces immediately.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

# Build a tiny .omg file, AOT-compile it, return the binary path. The
# binary is placed in TMPDIR_TEST so the runner can clean it up.
build_aot() {
    local src="$1" out="$2"
    "$OMG_NATIVE" --build "$src" "$out" >/dev/null 2>&1
    echo "$out"
}

# Run an OMG program two ways (interpreted and built) and assert the
# stdout matches. Useful for tests that don't need fancy stdin/stderr.
assert_both_paths() {
    local name="$1" src="$2" expected="$3"
    shift 3
    local interp_out native_out aot_bin
    interp_out=$("$OMG_NATIVE" --vm "$src" "$@" 2>&1) && interp_rc=0 || interp_rc=$?

    aot_bin="$TMPDIR_TEST/$(basename "$src" .omg)-aot"
    "$OMG_NATIVE" --build "$src" "$aot_bin" >/dev/null 2>&1
    native_out=$("$aot_bin" "$@" 2>&1) && native_rc=0 || native_rc=$?

    if [ "$interp_out" = "$expected" ] && [ "$native_out" = "$expected" ]; then
        pass "$name"
    else
        fail "$name" "interpreted:   $(printf '%q' "$interp_out")
      built:         $(printf '%q' "$native_out")
      expected:      $(printf '%q' "$expected")"
    fi
}

section "Builtins: subprocess"

# subprocess returns the child's exit code. We test this by spawning a
# shell that exits with a chosen status — predictable and uses no OMG.
cat > "$TMPDIR_TEST/subprocess_basic.omg" <<'EOF'
;;;omg
emit subprocess(["sh", "-c", "exit 0"])
emit subprocess(["sh", "-c", "exit 7"])
emit subprocess(["sh", "-c", "exit 42"])
EOF
assert_both_paths "subprocess returns child exit code" \
    "$TMPDIR_TEST/subprocess_basic.omg" \
    "0
7
42"

# Child stdout is inherited by the parent — we capture it normally.
cat > "$TMPDIR_TEST/subprocess_stdout.omg" <<'EOF'
;;;omg
emit "before"
alloc rc := subprocess(["sh", "-c", "echo from-child"])
emit "after"
emit rc
EOF
assert_both_paths "subprocess inherits stdout" \
    "$TMPDIR_TEST/subprocess_stdout.omg" \
    "before
from-child
after
0"

# Argv-list with multiple args: each becomes a separate shell argument.
cat > "$TMPDIR_TEST/subprocess_argv.omg" <<'EOF'
;;;omg
subprocess(["printf", "%s|%s|%s", "a", "b c", "d"])
emit ""
EOF
assert_both_paths "subprocess argv items stay separate" \
    "$TMPDIR_TEST/subprocess_argv.omg" \
    "a|b c|d"

# Failed exec (binary not found) is an error the program can catch, the
# same on every backend. (The native runtime used to fork first and
# hand back the child's exit code 127 instead.)
cat > "$TMPDIR_TEST/subprocess_missing.omg" <<'EOF'
;;;omg
try {
    alloc rc := subprocess(["/no/such/binary/anywhere"])
    emit "rc=" + rc
} except err {
    emit "caught"
}
EOF
assert_both_paths "subprocess missing-binary is catchable" \
    "$TMPDIR_TEST/subprocess_missing.omg" \
    "caught"

section "Builtins: exit"

# `exit(code)` propagates. We can't compare exit codes via stdout, so
# we run the binary and check $?.
cat > "$TMPDIR_TEST/exit_zero.omg" <<'EOF'
;;;omg
exit(0)
EOF
build_aot "$TMPDIR_TEST/exit_zero.omg" "$TMPDIR_TEST/exit_zero" >/dev/null
assert_exit_code "exit(0) → status 0" 0  "$TMPDIR_TEST/exit_zero"
assert_exit_code "exit(0) interpreted → 0" 0  "$OMG_NATIVE" --vm "$TMPDIR_TEST/exit_zero.omg"

cat > "$TMPDIR_TEST/exit_seven.omg" <<'EOF'
;;;omg
exit(7)
EOF
build_aot "$TMPDIR_TEST/exit_seven.omg" "$TMPDIR_TEST/exit_seven" >/dev/null
assert_exit_code "exit(7) → status 7" 7  "$TMPDIR_TEST/exit_seven"
assert_exit_code "exit(7) interpreted → 7" 7  "$OMG_NATIVE" --vm "$TMPDIR_TEST/exit_seven.omg"

# exit(code) doesn't return — emits after it never run.
cat > "$TMPDIR_TEST/exit_terminates.omg" <<'EOF'
;;;omg
emit "before"
exit(0)
emit "after"
EOF
assert_both_paths "exit terminates immediately" \
    "$TMPDIR_TEST/exit_terminates.omg" \
    "before"

section "Builtins: getpid"

# getpid returns a positive integer. We can't predict the exact value,
# so we just check it parses and is > 0.
cat > "$TMPDIR_TEST/getpid_positive.omg" <<'EOF'
;;;omg
alloc p := getpid()
if p > 0 {
    emit "ok"
} else {
    emit "fail: " + p
}
EOF
assert_both_paths "getpid returns positive int" \
    "$TMPDIR_TEST/getpid_positive.omg" \
    "ok"

# getpid is stable within one process (calling twice returns the same
# value), but differs between separate process invocations.
cat > "$TMPDIR_TEST/getpid_stable.omg" <<'EOF'
;;;omg
alloc a := getpid()
alloc b := getpid()
if a == b {
    emit "stable"
} else {
    emit "unstable"
}
EOF
assert_both_paths "getpid stable within one process" \
    "$TMPDIR_TEST/getpid_stable.omg" \
    "stable"

section "Builtins: stdin_readline"

# Read three lines, echo them. Final stdin_readline returns false on
# EOF; we flip a flag to break out of the loop. (Top-level `return` is
# not valid OMG; only `proc` bodies have it.)
cat > "$TMPDIR_TEST/readline_echo.omg" <<'EOF'
;;;omg
alloc done := false
loop done == false {
    alloc line := stdin_readline()
    if line == false {
        done := true
    } else {
        emit "got: " + line
    }
}
EOF
build_aot "$TMPDIR_TEST/readline_echo.omg" "$TMPDIR_TEST/readline_echo" >/dev/null

# Pipe three lines in; expect three "got: ..." lines plus clean exit.
expected="got: hello
got: world
got: !"
actual=$(printf 'hello\nworld\n!\n' | "$TMPDIR_TEST/readline_echo")
assert_eq "stdin_readline: native binary" "$expected" "$actual"

actual=$(printf 'hello\nworld\n!\n' | "$OMG_NATIVE" "$TMPDIR_TEST/readline_echo.omg")
assert_eq "stdin_readline: interpreted"   "$expected" "$actual"

# Empty stdin (immediate EOF) — should produce no output, clean exit 0.
assert_exit_code "stdin_readline: EOF clean exit (native)" 0 \
    bash -c "echo -n '' | '$TMPDIR_TEST/readline_echo'"
assert_exit_code "stdin_readline: EOF clean exit (interpreted)" 0 \
    bash -c "echo -n '' | '$OMG_NATIVE' '$TMPDIR_TEST/readline_echo.omg'"

# A line containing CR shouldn't include the CR in the result (Windows
# line ending stripping).
cat > "$TMPDIR_TEST/readline_crlf.omg" <<'EOF'
;;;omg
alloc line := stdin_readline()
emit "len=" + length(line)
emit "line=[" + line + "]"
EOF
build_aot "$TMPDIR_TEST/readline_crlf.omg" "$TMPDIR_TEST/readline_crlf" >/dev/null
expected="len=3
line=[abc]"
actual=$(printf 'abc\r\n' | "$TMPDIR_TEST/readline_crlf")
assert_eq "stdin_readline: strips trailing CRLF" "$expected" "$actual"

section "Builtins: input is read as it comes"

# Whoever writes the second half waits for an answer to the first, as somebody at a
# terminal does. A program that wants to have all of it before it looks at the
# first line would wait for ever.
cat > "$TMPDIR_TEST/as_it_comes.omg" <<'EOF'
;;;omg
proc answer(name) {
    alloc h := file_open(args[1] + name, "w")
    file_write(h, "!")
    file_close(h)
}
alloc input := none
if args[2] == "lines" {
    emit stdin_readline()
    answer(".1")
    emit stdin_readline()
    emit stdin_read()
} else {
    input := file_open("/dev/stdin", "rb")
    emit bytes_to_string(tcp_read(input, 100))
    answer(".1")
    emit file_read(input, 4)
    emit bytes_to_string(tcp_read(input, 6))
    emit tcp_read(input, 100)
}
emit stdin_readline()
EOF

as_it_comes() {
    local name="$1" how="$2" answer="$TMPDIR_TEST/as_it_comes.$RANDOM"
    shift 2
    local expected actual rest
    if [ "$how" = lines ]; then
        rest='two\r\nthree\nfour'
        expected=$'one\ntwo\nthree\nfour\nfalse'
    else
        rest='two\nthree\n'
        expected=$'one\n\n[116, 119, 111, 10]\nthree\n\n[]\nfalse'
    fi
    actual=$( (
        echo one
        for _ in $(seq 400); do
            [ -e "$answer.1" ] && break
            sleep 0.05
        done
        [ -e "$answer.1" ] && printf "$rest"
    ) | "$@" "$answer" "$how" | tr -d '\r')
    assert_eq "$name" "$expected" "$actual"
}
as_it_comes "stdin_readline: omg" lines "$OMG_NATIVE" "$TMPDIR_TEST/as_it_comes.omg"
as_it_comes "tcp_read of stdin: omg" pieces "$OMG_NATIVE" "$TMPDIR_TEST/as_it_comes.omg"
as_it_comes "stdin_readline: the interpreter" lines "$OMG_NATIVE" --vm "$TMPDIR_TEST/as_it_comes.omg"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/as_it_comes.omg" "$TMPDIR_TEST/as_it_comes.js"
    as_it_comes "stdin_readline: JavaScript" lines node "$TMPDIR_TEST/as_it_comes.js"
    as_it_comes "tcp_read of stdin: JavaScript" pieces node "$TMPDIR_TEST/as_it_comes.js"
fi

section "Builtins: stdin_read / stdin_read_bytes"

# stdin_read() slurps all of stdin to EOF as a UTF-8 string. The
# pipe-friendly counterpart to read_file().
cat > "$TMPDIR_TEST/stdin_read_text.omg" <<'EOF'
;;;omg
alloc text := stdin_read()
emit "len=" + length(text)
emit "first=" + text[0:5]
emit "last=" + text[length(text) - 4:]
EOF
build_aot "$TMPDIR_TEST/stdin_read_text.omg" "$TMPDIR_TEST/stdin_read_text" >/dev/null
expected="len=11
first=hello
last=orld"
actual=$(printf 'hello world' | "$TMPDIR_TEST/stdin_read_text")
assert_eq "stdin_read: AOT binary"      "$expected" "$actual"
actual=$(printf 'hello world' | "$OMG_NATIVE" "$TMPDIR_TEST/stdin_read_text.omg")
assert_eq "stdin_read: native interpreted" "$expected" "$actual"

# Empty stdin → empty string (NOT false, unlike stdin_readline). This
# matches read_file() semantics for an empty file.
cat > "$TMPDIR_TEST/stdin_read_empty.omg" <<'EOF'
;;;omg
alloc text := stdin_read()
emit "len=" + length(text)
EOF
build_aot "$TMPDIR_TEST/stdin_read_empty.omg" "$TMPDIR_TEST/stdin_read_empty" >/dev/null
actual=$(echo -n '' | "$TMPDIR_TEST/stdin_read_empty")
assert_eq "stdin_read: empty stdin → empty string (native)" "len=0" "$actual"
actual=$(echo -n '' | "$OMG_NATIVE" "$TMPDIR_TEST/stdin_read_empty.omg")
assert_eq "stdin_read: empty stdin → empty string (interpreted)" "len=0" "$actual"

# Multi-line input is preserved verbatim, including the trailing
# newline (read_file behaves the same way).
cat > "$TMPDIR_TEST/stdin_read_multiline.omg" <<'EOF'
;;;omg
alloc text := stdin_read()
emit "len=" + length(text)
emit "ends_with_newline=" + (text[length(text) - 1] == "\n")
EOF
build_aot "$TMPDIR_TEST/stdin_read_multiline.omg" "$TMPDIR_TEST/stdin_read_multiline" >/dev/null
expected="len=14
ends_with_newline=true"
actual=$(printf 'one\ntwo\nthree\n' | "$TMPDIR_TEST/stdin_read_multiline")
assert_eq "stdin_read: multi-line preserves newlines" "$expected" "$actual"

# stdin_read_bytes() is the binary-pipe form. Bytes 0-255 round-trip
# losslessly, including bytes that wouldn't be valid UTF-8.
cat > "$TMPDIR_TEST/stdin_read_bytes.omg" <<'EOF'
;;;omg
alloc bs := stdin_read_bytes()
emit "len=" + length(bs)
alloc i := 0
loop i < length(bs) {
    emit "b" + i + "=" + bs[i]
    i := i + 1
}
# What comes back is a byte list: it refuses a number that is no byte.
try {
    append(bs, 256)
    emit "took 256"
} except e {
    emit e
}
EOF
build_aot "$TMPDIR_TEST/stdin_read_bytes.omg" "$TMPDIR_TEST/stdin_read_bytes" >/dev/null
expected="len=4
b0=65
b1=66
b2=255
b3=0
ValueError: a byte list holds whole numbers from 0 to 255, not 256"
actual=$(printf '\x41\x42\xff\x00' | "$TMPDIR_TEST/stdin_read_bytes")
assert_eq "stdin_read_bytes: AOT preserves 0x00 / 0xff" "$expected" "$actual"
actual=$(printf '\x41\x42\xff\x00' | "$OMG_NATIVE" "$TMPDIR_TEST/stdin_read_bytes.omg")
assert_eq "stdin_read_bytes: interpreted preserves 0x00 / 0xff" "$expected" "$actual"

# Empty stdin → empty list.
cat > "$TMPDIR_TEST/stdin_read_bytes_empty.omg" <<'EOF'
;;;omg
alloc bs := stdin_read_bytes()
emit length(bs)
EOF
build_aot "$TMPDIR_TEST/stdin_read_bytes_empty.omg" "$TMPDIR_TEST/stdin_read_bytes_empty" >/dev/null
actual=$(echo -n '' | "$TMPDIR_TEST/stdin_read_bytes_empty")
assert_eq "stdin_read_bytes: empty stdin → empty list (native)" "0" "$actual"
actual=$(echo -n '' | "$OMG_NATIVE" "$TMPDIR_TEST/stdin_read_bytes_empty.omg")
assert_eq "stdin_read_bytes: empty stdin → empty list (interpreted)" "0" "$actual"

# Round-trip: read text via stdin_read_bytes, reassemble with
# bytes_to_string. Confirms the byte-list shape is identical to what
# string_bytes / file_open("rb") + file_read would produce.
cat > "$TMPDIR_TEST/stdin_round_trip.omg" <<'EOF'
;;;omg
alloc bs := stdin_read_bytes()
alloc s := bytes_to_string(bs)
emit s
EOF
build_aot "$TMPDIR_TEST/stdin_round_trip.omg" "$TMPDIR_TEST/stdin_round_trip" >/dev/null
actual=$(printf 'round trip' | "$TMPDIR_TEST/stdin_round_trip")
assert_eq "stdin_read_bytes round-trip via bytes_to_string" "round trip" "$actual"

section "Builtins: file_seek / file_tell / rb+ / wb+"

# Random-access read-after-write: write known bytes, seek mid-file,
# overwrite three of them, read everything back. Exercises wb+ (create
# for read+write+truncate) and the seek/tell pair.
cat > "$TMPDIR_TEST/seek_overwrite.omg" <<'EOF'
;;;omg
alloc h := file_open(args[1], "wb+")
file_write(h, [65, 66, 67, 68, 69, 70, 71, 72, 73, 74])
emit "wrote_at=" + file_tell(h)
file_seek(h, 4)
emit "seek_to=" + file_tell(h)
file_write(h, [120, 121, 122])
file_seek(h, 0)
alloc bs := file_read(h)
file_close(h)
emit "len=" + length(bs)
alloc i := 0
loop i < length(bs) {
    emit "b" + i + "=" + bs[i]
    i := i + 1
}
EOF
build_aot "$TMPDIR_TEST/seek_overwrite.omg" "$TMPDIR_TEST/seek_overwrite" >/dev/null

expected="wrote_at=10
seek_to=4
len=10
b0=65
b1=66
b2=67
b3=68
b4=120
b5=121
b6=122
b7=72
b8=73
b9=74"
actual=$("$OMG_NATIVE" "$TMPDIR_TEST/seek_overwrite.omg" "$TMPDIR_TEST/seek_a.bin")
assert_eq "wb+/seek/tell: interpreted" "$expected" "$actual"
actual=$("$TMPDIR_TEST/seek_overwrite" "$TMPDIR_TEST/seek_b.bin")
assert_eq "wb+/seek/tell: AOT binary"   "$expected" "$actual"
actual=$("$OMG_NATIVE" "$TMPDIR_TEST/seek_overwrite.omg" "$TMPDIR_TEST/seek_c.bin")
assert_eq "wb+/seek/tell: native interpreted" "$expected" "$actual"

# rb+ preserves existing contents (does NOT truncate). Create a file,
# reopen with rb+, overwrite the middle, and confirm the unwritten
# bytes survived.
cat > "$TMPDIR_TEST/rb_plus.omg" <<'EOF'
;;;omg
# Phase 1: create a 10-byte file (contents 0..9) via wb.
alloc h := file_open(args[1], "wb")
file_write(h, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9])
file_close(h)

# Phase 2: open existing for read+write WITHOUT truncating.
alloc h2 := file_open(args[1], "rb+")
file_seek(h2, 5)
file_write(h2, [99])
file_seek(h2, 0)
alloc bs := file_read(h2)
file_close(h2)
emit "len=" + length(bs)
alloc i := 0
loop i < length(bs) {
    emit "b" + i + "=" + bs[i]
    i := i + 1
}
EOF
build_aot "$TMPDIR_TEST/rb_plus.omg" "$TMPDIR_TEST/rb_plus" >/dev/null
expected="len=10
b0=0
b1=1
b2=2
b3=3
b4=4
b5=99
b6=6
b7=7
b8=8
b9=9"
actual=$("$OMG_NATIVE" "$TMPDIR_TEST/rb_plus.omg" "$TMPDIR_TEST/rbplus_a.bin")
assert_eq "rb+ preserves contents (interpreted)" "$expected" "$actual"
actual=$("$TMPDIR_TEST/rb_plus" "$TMPDIR_TEST/rbplus_b.bin")
assert_eq "rb+ preserves contents (AOT)"  "$expected" "$actual"

# file_seek with negative offset → ValueError.
cat > "$TMPDIR_TEST/seek_neg.omg" <<'EOF'
;;;omg
alloc h := file_open(args[1], "wb+")
file_write(h, [1, 2, 3])
try {
    file_seek(h, -1)
    emit "no-error"
} except err {
    emit "caught"
}
file_close(h)
EOF
actual=$("$OMG_NATIVE" "$TMPDIR_TEST/seek_neg.omg" "$TMPDIR_TEST/neg_a.bin" 2>&1)
assert_eq "file_seek negative offset rejected (interpreted)" "caught" "$actual"
build_aot "$TMPDIR_TEST/seek_neg.omg" "$TMPDIR_TEST/seek_neg" >/dev/null
actual=$("$TMPDIR_TEST/seek_neg" "$TMPDIR_TEST/neg_b.bin" 2>&1)
assert_eq "file_seek negative offset rejected (AOT)" "caught" "$actual"

# Invalid mode → ValueError.
cat > "$TMPDIR_TEST/bad_mode.omg" <<'EOF'
;;;omg
try {
    alloc h := file_open(args[1], "zzz")
    emit "no-error"
} except err {
    emit "caught"
}
EOF
actual=$("$OMG_NATIVE" "$TMPDIR_TEST/bad_mode.omg" "$TMPDIR_TEST/bad.bin" 2>&1)
assert_eq "file_open invalid mode rejected (interpreted)" "caught" "$actual"
build_aot "$TMPDIR_TEST/bad_mode.omg" "$TMPDIR_TEST/bad_mode" >/dev/null
actual=$("$TMPDIR_TEST/bad_mode" "$TMPDIR_TEST/bad_b.bin" 2>&1)
assert_eq "file_open invalid mode rejected (built)" "caught" "$actual"

section "Builtins: print"

# print(s) writes to stdout WITHOUT a trailing newline. Three prints
# in a row should produce one line.
cat > "$TMPDIR_TEST/print_no_newline.omg" <<'EOF'
;;;omg
print("a")
print("b")
print("c")
emit ""
EOF
assert_both_paths "print: no trailing newline" \
    "$TMPDIR_TEST/print_no_newline.omg" \
    "abc"

# print rejects non-strings with TypeError.
cat > "$TMPDIR_TEST/print_typeerror.omg" <<'EOF'
;;;omg
try {
    print(42)
} except err: TypeError {
    emit "a TypeError"
}
EOF
assert_both_paths "print: rejects non-string" \
    "$TMPDIR_TEST/print_typeerror.omg" \
    "a TypeError"

# === Builtins added for the HTTP server ===================================
# These exist in every way of running a program, so each is checked in
# every way this machine has: interpreted, built, built through C when
# there is a C compiler, and (for the ones JavaScript has) under node.

# `assert_every_path <name> <src> <expected> <js: yes|no> [args...]`
assert_every_path() {
    local name="$1" src="$2" expected="$3" js="$4"
    shift 4
    local stem got problems=""
    stem="$TMPDIR_TEST/$(basename "$src" .omg)"
    got=$("$OMG_NATIVE" --vm "$src" "$@" 2>&1)
    [ "$got" = "$expected" ] || problems="$problems
      interpreted:   $(printf '%q' "$got")"
    "$OMG_NATIVE" --build "$src" "$stem-built" >/dev/null 2>&1
    got=$("$stem-built" "$@" 2>&1)
    [ "$got" = "$expected" ] || problems="$problems
      built:         $(printf '%q' "$got")"
    if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != "c" ]; then
        "$OMG_NATIVE" --build "$src" "$stem-viac" --target c >/dev/null 2>&1
        got=$("$stem-viac" "$@" 2>&1)
        [ "$got" = "$expected" ] || problems="$problems
      through C:     $(printf '%q' "$got")"
    fi
    if [ "$js" = "yes" ] && command -v node >/dev/null 2>&1; then
        "$OMG_NATIVE" --emit-js "$src" "$stem.js" >/dev/null 2>&1
        got=$(node "$stem.js" "$@" 2>&1)
        [ "$got" = "$expected" ] || problems="$problems
      JavaScript:    $(printf '%q' "$got")"
    fi
    if [ -z "$problems" ]; then
        pass "$name"
    else
        fail "$name" "expected:      $(printf '%q' "$expected")$problems"
    fi
}

section "Builtins: file_read(h, max) / file_size / file_mtime / interrupted"

cat > "$TMPDIR_TEST/file_pieces.omg" <<'EOF'
;;;omg
alloc p := args[1]
alloc out := file_open(p, "w")
file_write(out, "hello, world\n")
file_close(out)
emit file_size(p)
alloc h := file_open(p, "r")
emit file_read(h, 5)
emit file_read(h, 100)
emit length(file_read(h, 10))
file_close(h)
alloc hb := file_open(p, "rb")
emit file_read(hb, 3)
file_close(hb)
alloc m := file_mtime(p)
alloc now := time_ms()
emit m > now - 60000 and m < now + 60000
try {
    file_size(p + ".missing")
} except err {
    emit "no such file"
}
emit interrupted()
EOF
assert_every_path "a file read a piece at a time, its size and its age" \
    "$TMPDIR_TEST/file_pieces.omg" \
    "13
hello
, world

0
[104, 101, 108]
true
no such file
0" yes "$TMPDIR_TEST/file_pieces.txt"

section "Imports from packages/"

# A project with two packages, one of which needs the other. Files in
# directories below, and those of a package, find the same ones, and a
# module that is reached in several ways is there once.
PK="$TMPDIR_TEST/pk/packages/app"              # the name must not confuse it
mkdir -p "$PK/src/deep" "$PK/packages/shapes" "$PK/packages/round/lib" "$TMPDIR_TEST/pk/plain"
echo 'name = "app"' > "$PK/omg.toml"
echo 'name = "shapes"' > "$PK/packages/shapes/omg.toml"
echo 'name = "round"' > "$PK/packages/round/omg.toml"
printf ';;;omg\n%s\n' 'import "packages/shapes" as shapes
import "src/deep/more.omg" as more
import "packages/round" as round
emit f"{shapes.area(3)} {more.go()} {round.count()}"' > "$PK/main.omg"
printf ';;;omg\n%s\n' 'import "packages/shapes" as shapes
import "packages/round/lib/two.omg" as two
proc go() { return f"{shapes.area(1)} {two.two()}" }' > "$PK/src/deep/more.omg"
printf ';;;omg\n%s\n' 'import "packages/round" as round
proc area(n) { return round.half(n * 2) }' > "$PK/packages/shapes/shapes.omg"
printf ';;;omg\n%s\n' 'import "packages/round/lib/two" as t
emit "round is loaded"
alloc st := {n: 0}
proc half(n) {
    st.n += 1
    return n // t.two()
}
proc count() { return st.n }' > "$PK/packages/round/round.omg"
printf ';;;omg\n%s\n' 'proc two() { return 2 }' > "$PK/packages/round/lib/two.omg"
pk_said="round is loaded
3 1 2 2"
assert_every_path "packages are found from the project and from one another" "$PK/main.omg" "$pk_said" yes
assert_eq "the same from the directory above, from one below, and from a package" "$pk_said|$pk_said|round is loaded
5" \
    "$(cd "$PK/.." && "$OMG_NATIVE" app/main.omg 2>&1)|$(cd "$PK/src/deep" && "$OMG_NATIVE" ../../main.omg 2>&1)|$(cd "$PK/packages/shapes" && printf ';;;omg\nimport "shapes.omg" as s\nemit s.area(5)\n' > t.omg && "$OMG_NATIVE" t.omg 2>&1)"

# Nothing outside the project is searched, and only for packages/.
mkdir -p "$PK/packages/round/packages" "$TMPDIR_TEST/pk/packages/other"
printf ';;;omg\n' > "$TMPDIR_TEST/pk/packages/other/other.omg"
printf ';;;omg\nimport "packages/other" as o\n' > "$PK/other.omg"
printf ';;;omg\nimport "packages/other" as o\n' > "$TMPDIR_TEST/pk/plain/other.omg"
printf ';;;omg\nimport "deep/more.omg" as o\n' > "$PK/src/deep/wrong.omg"
for pk_file in "$PK/other.omg" "$TMPDIR_TEST/pk/plain/other.omg" "$PK/src/deep/wrong.omg"; do
    assert_contains "$(basename "$(dirname "$pk_file")")/$(basename "$pk_file") finds nothing" "ModuleImportError" "$("$OMG_NATIVE" "$pk_file" 2>&1)"
done
assert_contains "the error says where it was looked for" "packages/other/other.omg" "$("$OMG_NATIVE" "$PK/other.omg" 2>&1)"
# A path that is there as it is written comes first, as before.

mkdir -p "$PK/src/deep/packages/round"
printf ';;;omg\nemit "beside"\n' > "$PK/src/deep/packages/round/round.omg"
printf ';;;omg\nimport "packages/round/round.omg" as r\n' > "$PK/src/deep/first.omg"
assert_eq "a file beside the one that imports it comes first" "beside" "$("$OMG_NATIVE" "$PK/src/deep/first.omg" 2>&1)"

section "Builtins: file_info, remove_dir, std/files, and the program's own streams by name"

cat > "$TMPDIR_TEST/file_info.omg" <<'EOF'
;;;omg
alloc d := args[1]
alloc h := file_open(d + "/f", "w")
file_write(h, "12345")
file_close(h)
alloc i := file_info(d + "/f")
emit [i.kind, i.size, i.mtime == file_mtime(d + "/f"), i.mode & 256]
emit [file_info(d).kind, file_info(d, true).kind]
emit [file_info(d + "/none"), file_info(d + "/none", true), file_info(d + "/f/none")]
emit call_builtin("file_info", [d + "/f"]).size
emit call_builtin("file_info", [d + "/f", false]).size
make_dir(d + "/empty")
proc kind_of(run) {
    try { run() } except e { return e[0:str_find(e, ":")] }
    return "no error"
}
for bad in [proc() { file_info(3) }, proc() { file_info(d, 1) }, proc() { remove_dir(d) },
    proc() { remove_dir(d + "/f") }, proc() { file_remove(d + "/empty") }, proc() { remove_dir(d + "/none") },
    proc() { remove_dir("") }, proc() { remove_dir(4) }] {
    emit kind_of(bad)
}
emit remove_dir(d + "/empty") == none and file_info(d + "/empty") == none
file_remove(d + "/f")
EOF
mkdir -p "$TMPDIR_TEST/info"
assert_every_path "file_info tells what is at a path, remove_dir takes an empty directory away" \
    "$TMPDIR_TEST/file_info.omg" \
    "[\"file\", 5, true, 256]
[\"dir\", \"dir\"]
[none, none, none]
5
5
TypeError
TypeError
FileError.NotEmpty
FileError.WrongKind
FileError.WrongKind
FileError.NotFound
FileError.NotFound
TypeError
true" yes "$TMPDIR_TEST/info"

cat > "$TMPDIR_TEST/trees.omg" <<'EOF'
;;;omg
import "std/files" as files
alloc d := args[1] + "/tree"
files.remove_tree(d)
for name in ["/b/c", "/a", "/b/e"] { make_dir(d + name) }
for name in ["/b/c/one", "/b/two", "/three"] { file_close(file_open(d + name, "w")) }
for path in files.walk(d) { emit path[length(d):] }
files.remove_tree(d + "/three")
files.remove_tree(d + "/b")
emit read_dir(d)
files.remove_tree(d)
emit file_info(d) == none
EOF
assert_every_path "std/files walks a directory and removes it" \
    "$TMPDIR_TEST/trees.omg" \
    "/a
/b
/b/c
/b/c/one
/b/e
/b/two
/three
[\"a\"]
true" yes "$TMPDIR_TEST/info"

if [ -z "$OMG_WINDOWS" ]; then
    mkdir -p "$TMPDIR_TEST/links/kept"
    printf 12345 > "$TMPDIR_TEST/links/f"
    printf x > "$TMPDIR_TEST/links/kept/file"
    chmod 640 "$TMPDIR_TEST/links/f"
    cat > "$TMPDIR_TEST/file_links.omg" <<'EOF'
;;;omg
import "std/files" as files
alloc d := args[1] + "/"
make_dir(d + "tree")
for pair in [["../f", "to-f"], ["../kept", "to-dir"], ["nowhere", "to-nothing"]] {
    subprocess(["ln", "-s", pair[0], d + "tree/" + pair[1]])
}
emit file_info(d + "f").mode
for name in ["to-f", "to-dir", "to-nothing"] {
    alloc there := file_info(d + "tree/" + name, true)
    emit [file_info(d + "tree/" + name).kind, there == none ? none : there.kind]
}
emit [file_info(d + "tree/to-f").size, file_info(d + "tree/to-f", true).size]
emit file_info("/dev/null").kind
# What a link leads to stays.
emit length(files.walk(d + "tree"))
try { remove_dir(d + "tree/to-dir") } except e { emit e[0:str_find(e, ":")] }
files.remove_tree(d + "tree")
emit [file_exists(d + "tree"), file_exists(d + "kept/file"), file_exists(d + "f")]
EOF
    assert_every_path "file_info and links, permissions and devices" \
        "$TMPDIR_TEST/file_links.omg" \
        "416
[\"link\", \"file\"]
[\"link\", \"dir\"]
[\"link\", none]
[4, 5]
other
3
FileError.WrongKind
[false, true, true]" yes "$TMPDIR_TEST/links"
fi

# The numbers of the system, against what its own stat says: GNU's, or the
# one of macOS.
if [ "$(uname -s)" = Linux ] || [ "$(uname -s)" = Darwin ]; then
    mkdir -p "$TMPDIR_TEST/stat/dir"
    printf 12345 > "$TMPDIR_TEST/stat/file"
    ln "$TMPDIR_TEST/stat/file" "$TMPDIR_TEST/stat/again"
    ln -s file "$TMPDIR_TEST/stat/link"
    mkfifo "$TMPDIR_TEST/stat/pipe"
    touch -a -t 200102030405.06 "$TMPDIR_TEST/stat/file"
    cat > "$TMPDIR_TEST/file_stat.omg" <<'EOF'
;;;omg
alloc d := args[1] + "/"
for name in ["file", "again", "link", "pipe", "dir"] {
    alloc i := file_info(d + name)
    emit [i.dev, i.inode, i.blocks, i.links, i.atime // 1000, i.mtime // 1000, i.ctime // 1000, i.special, i.block_size]
}
alloc null := file_info("/dev/null")
emit [null.kind, null.special, null.rdev > 0]
EOF
    stat_lines() {
        local name what
        for name in file again link pipe dir; do
            what='""'
            [ "$name" = pipe ] && what='"pipe"'
            if [ "$(uname -s)" = Darwin ]; then
                echo "[$(/usr/bin/stat -f '%d, %i, %b, %l, %a, %m, %c' "$TMPDIR_TEST/stat/$name"), $what, $(/usr/bin/stat -f %k "$TMPDIR_TEST/stat/$name")]"
            else
                echo "[$(stat -c '%d, %i, %b, %h, %X, %Y, %Z' "$TMPDIR_TEST/stat/$name"), $what, $(stat -c %o "$TMPDIR_TEST/stat/$name")]"
            fi
        done
        echo "[\"other\", \"char\", true]"
    }
    assert_every_path "file_info says what the system's stat says" "$TMPDIR_TEST/file_stat.omg" \
        "$(stat_lines)" yes "$TMPDIR_TEST/stat"
fi

cat > "$TMPDIR_TEST/disk_space.omg" <<'EOF'
;;;omg
alloc d := disk_space(".")
emit dict_keys(d)
emit d.total > 0 and d.used > 0 and d.free >= 0
emit d.used + d.free <= d.total
emit disk_space(args[1]).total == disk_space(args[2]).total
emit [d.files_free >= 0, d.block_size >= 512, d.total % d.block_size]
for bad in [proc() { disk_space(3) }, proc() { disk_space("no/such/place") }] {
    try { bad() } except e { emit e[0:str_find(e, ":")] }
}
EOF
assert_every_path "disk_space tells how full a disk is" "$TMPDIR_TEST/disk_space.omg" \
    "[\"total\", \"used\", \"free\", \"files\", \"files_free\", \"block_size\"]
true
true
true
[true, true, 0]
TypeError
FileError.NotFound" yes "$TMPDIR_TEST" "$TMPDIR_TEST/disk_space.omg"

# Owner, group and number of names; and the time of the last write.
cat > "$TMPDIR_TEST/times.omg" <<'EOF'
;;;omg
alloc f := args[1] + "/timed"
file_close(file_open(f, "w"))
alloc i := file_info(f)
emit [type_of(i.uid), type_of(i.gid), i.links]
for ms in [1000000000000, 0, -86400000, 1234567890123 // 1000 * 1000, 4102444800000] {
    file_set_mtime(f, ms)
    # On Windows, Node takes a time before 1970 for one after 2106.
    alloc off := ms < 0 and current_dir[1] == ":" and str_find(executable_path(), "node") >= 0 ? 4294967296000 : 0
    emit [file_mtime(f) - ms - off, file_info(f).mtime - ms - off]
}
file_set_mtime(args[1], 1000000000000)
emit file_mtime(args[1])
file_remove(f)
for bad in [proc() { file_set_mtime(f, 0) }, proc() { file_set_mtime(3, 0) }, proc() { file_set_mtime(f, "now") },
    proc() { file_set_mtime(args[1], 1 << 60) }] {
    try { bad() } except e { emit e[0:str_find(e, ":")] }
}
EOF
mkdir -p "$TMPDIR_TEST/times"
assert_every_path "file_set_mtime sets the time of the last write" "$TMPDIR_TEST/times.omg" \
    "[2, 2, 1]
[0, 0]
[0, 0]
[0, 0]
[0, 0]
[0, 0]
1000000000000
FileError.NotFound
TypeError
TypeError
ValueError" yes "$TMPDIR_TEST/times"

# Users: who this program is, whom a file belongs to, a program as
# somebody else, and who is at the other end of a local socket.
if [ -z "$OMG_WINDOWS" ]; then
    cat > "$TMPDIR_TEST/user_ids.omg" <<'EOF'
;;;omg
alloc me := user_ids()
emit dict_keys(me)
emit [me.uid == int(args[2]), me.gid == int(args[3]), type_of(me.groups)]
alloc f := args[1]
file_close(file_open(f, "w"))
alloc before := file_info(f)
file_set_owner(f, me.uid, -1)
file_set_owner(f, -1, -1)
emit [before.uid == me.uid, file_info(f).uid == me.uid, file_info(f).gid == before.gid]
for bad in [proc() { file_set_owner(f + "/none", -1, -1) }, proc() { file_set_owner(f, -2, 0) },
    proc() { file_set_owner(f, 0, 4294967295) }, proc() { file_set_owner(3, 0, 0) }, proc() { file_set_owner(f, "0", 0) }] {
    try { bad() emit "no error" } except e { emit e[0:str_find(e, ":")] }
}
EOF
    assert_every_path "user_ids and file_set_owner" "$TMPDIR_TEST/user_ids.omg" \
        "[\"uid\", \"gid\", \"groups\"]
[true, true, 5]
[true, true, true]
FileError.NotFound
ValueError
ValueError
TypeError
TypeError" yes "$TMPDIR_TEST/owned" "$(id -u)" "$(id -g)"

    cat > "$TMPDIR_TEST/as_user.omg" <<'EOF'
;;;omg
import "std/files" as files
proc run(argv, user, more) {
    alloc o := {stdout: "pipe", stderr: "null", user: user}
    for k in dict_keys(more) { o[k] := more[k] }
    alloc p := process_start(argv, o)
    alloc text := ""
    loop p.stdout != none {
        alloc part := tcp_read(p.stdout, 4096)
        if length(part) == 0 { break }
        for c in bytes_to_string(part) { text := text + (c == "\n" ? "." : c) }
    }
    if p.stdout != none { tcp_close(p.stdout) }
    return [process_wait(p.process, -1), text]
}
proc show(f) {
    try { emit f() } except e { emit e[0:str_find(e, ":")] }
}
alloc ids := ["sh", "-c", "id -u; id -g"]
# What can never be a user.
for bad in [{uid: 1}, {gid: 1}, {uid: -1, gid: 1}, {uid: 4294967295, gid: 1}, {uid: "1", gid: 1},
    {uid: 1, gid: 1, groups: 5}, {uid: 1, gid: 1, groups: ["x"]}, {uid: 1, gid: 1, name: "x"}, 5] {
    show(proc() { return process_start(["true"], {user: bad}) })
}
if user_ids().uid != 0 {
    # Only root becomes somebody else.
    show(proc() { return run(ids, {uid: 12345, gid: 77}, {}) })
    exit(0)
}
emit "root"
alloc d := args[1] + "/users"
files.remove_tree(d)
make_dir(d)
chmod(d, 493)
alloc secret := d + "/secret"
alloc h := file_open(secret, "w")
file_write(h, "hidden\n")
file_close(h)
chmod(secret, 384)
file_set_owner(secret, 12345, 78)
emit [file_info(secret).uid, file_info(secret).gid]
file_set_owner(secret, -1, 79)
emit [file_info(secret).uid, file_info(secret).gid]
make_link("secret", d + "/link")
file_set_owner(d + "/link", 1, 1)
emit [file_info(d + "/link").uid, file_info(secret).uid]
file_remove(d + "/link")

emit run(ids, {uid: 12345, gid: 77}, {})
emit run(ids, {uid: 12345, gid: 77, groups: [29, 44]}, {})
if file_exists("/proc/self/status") {
    alloc groups := ["sh", "-c", "grep -E '^(Uid|Gid|Groups):' /proc/self/status | tr -s '\\t ' ' '"]
    emit run(groups, {uid: 12345, gid: 77, groups: [29, 44]}, {})
    emit run(groups, {uid: 12345, gid: 77}, {})
}
# There is no way back.
emit run(["sh", "-c", "chown 12345 '" + d + "' || echo no"], {uid: 12345, gid: 77}, {})
# The program and the files of its streams have the rights of the user.
emit run(["cat", secret], {uid: 12345, gid: 5}, {})
emit run(["cat", secret], {uid: 12346, gid: 5}, {})[0] == 0
emit run(["cat"], {uid: 12345, gid: 5}, {stdin: "<" + secret})
show(proc() { return run(["cat"], {uid: 12346, gid: 5}, {stdin: "<" + secret}) })
alloc into := {stdout: ">" + d + "/new", stderr: "stdout"}
show(proc() { return run(["echo", "hi"], {uid: 12346, gid: 5}, into) })
chmod(d, 511)
emit run(["sh", "-c", "echo hi; echo ho >&2"], {uid: 12346, gid: 5}, into)
emit [file_info(d + "/new").uid, read_file(d + "/new")]
chmod(d, 448)
show(proc() { return run(["pwd"], {uid: 12345, gid: 5}, {dir: d}) })
show(proc() { return run(["/no-such-program"], {uid: 12345, gid: 5}, {}) })
# A terminal belongs to who works at it.
alloc p := process_start(["sh", "-c", "test -O \"$(tty)\" && echo mine"], {pty: true, user: {uid: 12345, gid: 77}})
# Read first: on macOS a program does not end before what it wrote to its
# terminal has been read.
alloc said := ""
loop true {
    alloc more := pty_read(p.pty)
    if more == false { break }
    if more == "" { sleep_ms(5) }
    said := said + more
}
emit [process_wait(p.process, -1), said[0:4]]
pty_close(p.pty)
files.remove_tree(d)
emit file_info(d) == none
EOF
    # As root where that is to be had: here, or on a machine of CI's.
    as_root=""
    if [ "$(id -u)" != 0 ] && [ -n "${CI:-}" ] && sudo -n true 2>/dev/null; then
        as_root="sudo -n"
    fi
    users_dir=$(mktemp -d /tmp/omg-users.XXXXXX)
    chmod 755 "$users_dir"
    refused="ValueError
ValueError
ValueError
ValueError
TypeError
TypeError
TypeError
ValueError
TypeError"
    proc_status=""
    [ -e /proc/self/status ] && proc_status="
[0, \"Uid: 12345 12345 12345 12345.Gid: 77 77 77 77.Groups: 29 44 .\"]
[0, \"Uid: 12345 12345 12345 12345.Gid: 77 77 77 77.Groups: .\"]"
    expected="$refused
root
[12345, 78]
[12345, 79]
[1, 12345]
[0, \"12345.77.\"]
[0, \"12345.77.\"]$proc_status
[0, \"no.\"]
[0, \"hidden.\"]
false
[0, \"hidden.\"]
FileError.Denied
FileError.Denied
[0, \"\"]
[12346, \"hi\\nho\\n\"]
FileError.Denied
ProcessError.NotFound
[0, \"mine\"]
true"
    if [ "$(id -u)" != 0 ] && [ -z "$as_root" ]; then
        expected="$refused
ProcessError.Denied"
    fi
    users_ways="interpreted built"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/as_user.omg" "$TMPDIR_TEST/as_user-built" >/dev/null 2>&1
    if [ -n "$(omg_c_compiler)" ]; then
        users_ways="$users_ways viac"
        "$OMG_NATIVE" --build "$TMPDIR_TEST/as_user.omg" "$TMPDIR_TEST/as_user-viac" --target c >/dev/null 2>&1
    fi
    for way in $users_ways; do
        # In a directory that everybody can look at: a shell on macOS
        # complains of any other.
        (
            cd / || exit 1
            if [ "$way" = interpreted ]; then
                within 120 $as_root "$OMG_NATIVE" --vm "$TMPDIR_TEST/as_user.omg" "$users_dir"
            else
                within 120 $as_root "$TMPDIR_TEST/as_user-$way" "$users_dir"
            fi
        ) > "$TMPDIR_TEST/as_user.out" 2>&1
        got=$(cat "$TMPDIR_TEST/as_user.out")
        assert_eq "a program as another user, and its files${as_root:+, with sudo} ($way)" "$expected" "$got"
    done
    $as_root rm -rf "$users_dir"

    cat > "$TMPDIR_TEST/peer_user.omg" <<'EOF'
;;;omg
alloc me := user_ids()
alloc s := tcp_listen("unix:" + args[1], 0)
alloc c := tcp_connect("unix:" + args[1], 0)
alloc a := tcp_accept(s)
for h in [a, c] {
    alloc who := tcp_peer_user(h)
    emit [who.pid == getpid(), who.uid == me.uid, who.gid == me.gid]
}
alloc port := int(args[2])
alloc s2 := tcp_listen("127.0.0.1", port)
alloc c2 := tcp_connect("127.0.0.1", port)
alloc a2 := tcp_accept(s2)
emit [tcp_peer_user(c2) == none, tcp_peer_user(a2) == none]
for bad in [proc() { tcp_peer_user("x") }, proc() { tcp_peer_user(77777) }, proc() { tcp_peer_user(s) }] {
    try { bad() emit "no error" } except e { emit e[0:str_find(e, ":")] }
}
file_remove(args[1])
EOF
    assert_every_path "tcp_peer_user tells who is at the other end of a local socket" "$TMPDIR_TEST/peer_user.omg" \
        "[true, true, true]
[true, true, true]
[true, true]
TypeError
ValueError
ValueError" no "$TMPDIR_TEST/peer.sock" 19884
fi

# Links, to a file, to a directory and to nothing.
cat > "$TMPDIR_TEST/make_link.omg" <<'EOF'
;;;omg
alloc d := args[1]
file_close(file_open(d + "/one", "w"))
make_dir(d + "/sub")
emit make_link("one", d + "/short") == none
make_link("sub", d + "/dir")
make_link("nowhere/é", d + "/broken")
emit [file_info(d + "/" + n).kind for n in ["short", "dir", "broken"]]
emit [file_info(d + "/dir", true).kind, file_info(d + "/broken", true), file_exists(d + "/short")]
emit [link_target(d + "/short"), link_target(d + "/dir"), length(link_target(d + "/broken"))]
for bad in [proc() { make_link("one", d + "/short") }, proc() { link_target(d + "/one") },
    proc() { link_target(d + "/none") }, proc() { link_target(1) }, proc() { make_link("a", 2) }] {
    try { bad() } except e { emit e[0:str_find(e, ":")] }
}
file_remove(d + "/short")
file_remove(d + "/broken")
file_remove(d + "/dir")
remove_dir(d + "/sub")
emit read_dir(d)
file_remove(d + "/one")
EOF
mkdir -p "$TMPDIR_TEST/make_link"
assert_every_path "make_link makes a link, and link_target reads it" "$TMPDIR_TEST/make_link.omg" \
    "true
[\"link\", \"link\", \"link\"]
[\"dir\", none, true]
[\"one\", \"sub\", 9]
FileError.Exists
FileError.WrongKind
FileError.NotFound
TypeError
TypeError
[\"one\"]" yes "$TMPDIR_TEST/make_link"

# files.copy: no rights that somebody has lent to a program, through no link in the way, twice.
cat > "$TMPDIR_TEST/copy.omg" <<'EOF'
;;;omg
import "std/files" as files
alloc d := files.temp_dir()
proc at(name) { return d + "/" + name }
proc mode(name) { return f"{file_info(at(name)).mode:o}" }
proc err(fn) { try { fn() } except e { return str_find(e, " is there, and is no ") > 0 ? "in the way" : e[:str_find(e, ":")] } return "fine" }
proc put(name, text) { files.save(at(name), text) }

make_dir(at("su"))
put("su/id", "x")
chmod(at("su/id"), 0o4755)
chmod(at("su"), 0o2750)
files.copy(at("su"), at("su2"))
files.copy(at("su/id"), at("id"))
emit [mode("su2"), mode("su2/id"), mode("id")]

make_dir(at("outside"))
put("outside/x", "precious")
chmod(at("outside"), 0o700)
make_dir(at("t"))
make_dir(at("s/sub"))
put("s/sub/x", "new")
make_link("../outside", at("t/sub"))
emit [err(proc() { files.copy(at("s"), at("t")) }), read_file(at("outside/x")), mode("outside")]
file_remove(at("t/sub"))
put("s/x", "newer")
make_link("../outside/x", at("t/x"))
files.copy(at("s"), at("t"))
emit [read_file(at("t/x")), file_info(at("t/x")).kind, read_file(at("t/sub/x")), read_file(at("outside/x"))]

make_dir(at("a"))
put("a/x", "one")
make_link("x", at("a/link"))
chmod(at("a/x"), 0o444)
files.copy(at("a"), at("b"))
put("b/more", "")
put("a/x", "two")
files.copy(at("a"), at("b"))
emit [read_file(at("b/x")), mode("b/x"), link_target(at("b/link")), read_dir(at("b"))]
emit [err(proc() { files.copy(at("a/x"), at("b")) }), err(proc() { files.copy(at("a"), at("b/x")) })]

# The link that is named is what it leads to, those in a folder are links.
make_link("a/x", at("now"))
make_link("nowhere", at("dead"))
files.copy(at("now"), at("t/now"))
emit [file_info(at("t/now")).kind, file_info(at("b/link")).kind, err(proc() { files.copy(at("dead"), at("t/dead")) })]
make_link("t/now", at("into"))
put("a/x", "three")
files.copy(at("a/x"), at("into"))
emit [file_info(at("into")).kind, read_file(at("t/now")), read_dir(at("t"))]

# As deep as a path can be long, with few folders open.
alloc p := "deep"
for i in 0..300 { p += "/d" }
make_dir(at(p))
put(p + "/f", "deep")
files.copy(at("deep"), at("too"))
emit read_file(at("too" + p[4:] + "/f"))
files.remove_tree(d)
EOF
cat > "$TMPDIR_TEST/copy_private.omg" <<'EOF'
;;;omg
import "std/files" as files
alloc d := files.temp_dir()
proc at(name) { return d + "/" + name }
proc mode(name) { return f"{file_info(at(name)).mode:o}" }
make_dir(at("private/in"))
files.save(at("private/a"), "secret")
files.save(at("private/in/b"), "secret")
chmod(at("private"), 0o711)
chmod(at("private/in"), 0o700)
make_dir(at("there"))
chmod(at("there"), 0o777)

# While it copies: a pipe in the place of a file that is read, so that it has to wait.
make_fifo(at("pipe"), 0o600)
try { files.copy(at("pipe"), at("x")) } except e { emit e[:str_find(e, ":")] }
make_fifo(at("private/in/pipe"), 0o600)
try { files.copy(at("private"), at("public")) } except e { emit e[-20:] }
emit file_exists(at("public"))
file_remove(at("private/in/pipe"))

# A folder in the way of a file: what was made before has its permissions, and no more.
make_dir(at("there/in/b"))
try { files.copy(at("private"), at("there")) } except e { emit e[-15:] }
emit [mode("there"), mode("there/in"), mode("there/a")]
files.remove_tree(d)
EOF
if [ -z "$OMG_WINDOWS" ]; then
    assert_every_path "files.copy: permissions, links, and what is there already" "$TMPDIR_TEST/copy.omg" \
        "[\"750\", \"755\", \"755\"]
[\"in the way\", \"precious\", \"700\"]
[\"newer\", \"file\", \"new\", \"precious\"]
[\"two\", \"444\", \"x\", [\"link\", \"more\", \"x\"]]
[\"in the way\", \"FileError.Exists\"]
[\"file\", \"link\", \"FileError.NotFound\"]
[\"link\", \"three\", [\"now\", \"sub\", \"x\"]]
deep" yes
    for way in "" --vm; do
        assert_eq "files.copy: private folders stay private ($way)" "FileError.WrongKind
/in/pipe' is no file
false
 and is no file
[\"711\", \"700\", \"644\"]" "$("$OMG_NATIVE" $way "$TMPDIR_TEST/copy_private.omg" 2>&1)"
    done
fi

# std/zones has the past of all zones for systems without files of it. Where there are files of
# the same release, both have to say the same at each change and at moments between them.
cat > "$TMPDIR_TEST/zones_past.omg" <<'EOF'
;;;omg
import "std/random" as random
import "std/str" as str
import "std/time" as time
import "std/zones" as zones
alloc r := random.Source(5)
alloc names := zones.names()
for [_, its] in zones._OTHERS { for each in its { append(names, str.split(each, " ")[0]) } }
emit length(names) > 590
for name in names {
    alloc files := time._zone_file("/usr/share/zoneinfo/" + name)
    if files == none { continue }           # some are in a package of their own
    alloc table := time._by_table(name)
    alloc moments := [r.between(0, 4102444800) for _ in 0..40]
    for sec in files.times { if sec > 3600 { append(moments, sec - 1) append(moments, sec) append(moments, sec + 3600) } }
    alloc wrong := [time.iso(sec * 1000) for sec in moments if time._clock_at(files, sec) != time._clock_at(table, sec)]
    if length(wrong) > 0 { emit f"{name}: {length(wrong)} differ, the first at {wrong[0]}" }
}
EOF
if [ "$(head -n 1 /usr/share/zoneinfo/tzdata.zi 2>/dev/null)" = "# version $(sed -n 's/.*from release \([0-9a-z]*\) of the IANA.*/\1/p' std/zones.omg)" ]; then
    assert_eq "std/zones: the past of all zones is that of the system's files" "true" "$("$OMG_NATIVE" "$TMPDIR_TEST/zones_past.omg" 2>&1)"
fi

# std/path: what separates the parts of a path is up to the system. It takes the variable OS
# for that, so both ways can be tried on every one.
cat > "$TMPDIR_TEST/path_ways.omg" <<'EOF'
;;;omg
import "std/path" as path
for p in ["\\a", "C:/a", "C:\\a", "C:a", "C:", ":a", "a\\b/", "\\\\pc\\share\\x"] {
    emit [p, path.is_abs(p), path.normalize(p), path.dirname(p), path.basename(p), path.split_parts(p)]
}
emit [path.normalize("C:\\foo\\bar\\..\\baz\\"), path.join("C:\\a", "b\\..\\c"), path.join("C:", "foo"), path.join("d", "one\\"), path.join("d", "\\x"), path.join("d", "..\\x")]
emit [path.dirname("C:/"), path.basename("C:/"), path.with_ext("a.b\\c", "d"), path.stem("a\\b.c"), path.ext("a.b\\c")]
emit [path.join_all(p) for p in [["C:", "a"], ["C:a", "..", "b"], ["./C:", "a", "b"], ["a", "C:", "..", "b"], ["C:/", "..", "a"], ["a", "b\\..", "\\c", "d"]]]
EOF
assert_eq "std/path on Windows: \\ separates, and there are drives" '["\\a", true, "/a", "/", "a", ["/", "a"]]
["C:/a", true, "C:/a", "C:/", "a", ["C:/", "a"]]
["C:\\a", true, "C:/a", "C:/", "a", ["C:/", "a"]]
["C:a", false, "C:a", "C:", "a", ["C:", "a"]]
["C:", false, "C:", "C:", "", ["C:"]]
[":a", false, ":a", ".", ":a", [":a"]]
["a\\b/", false, "a/b", "a", "b", ["a", "b"]]
["\\\\pc\\share\\x", true, "//pc/share/x", "//pc/share/", "x", ["//pc/share/", "x"]]
["C:/foo/baz", "C:/a/c", "C:foo", "d/one", "/x", "x"]
["C:/", "", "a.b/c.d", "b", ""]
["C:a", "C:b", "C:a/b", "a/b", "C:/a", "/c/d"]' "$(OS=Windows_NT "$OMG_NATIVE" "$TMPDIR_TEST/path_ways.omg" 2>&1 | tr -d '\r')"
assert_eq "std/path elsewhere: \\ and : are letters of a name" '["\\a", false, "\\a", ".", "\\a", ["\\a"]]
["C:/a", false, "C:/a", "C:", "a", ["C:", "a"]]
["C:\\a", false, "C:\\a", ".", "C:\\a", ["C:\\a"]]
["C:a", false, "C:a", ".", "C:a", ["C:a"]]
["C:", false, "C:", ".", "C:", ["C:"]]
[":a", false, ":a", ".", ":a", [":a"]]
["a\\b/", false, "a\\b", ".", "a\\b", ["a\\b"]]
["\\\\pc\\share\\x", false, "\\\\pc\\share\\x", ".", "\\\\pc\\share\\x", ["\\\\pc\\share\\x"]]
["C:\\foo\\bar\\..\\baz\\", "C:\\a/b\\..\\c", "C:/foo", "d/one\\", "d/\\x", "d/..\\x"]
[".", "C:", "a.d", "a\\b", ".b\\c"]
["C:/a", "b", "C:/a/b", "a/b", "a", "a/b\\../\\c/d"]' "$(OS=other "$OMG_NATIVE" "$TMPDIR_TEST/path_ways.omg" 2>&1 | tr -d '\r')"

# Files with such names, found with read_dir, are the ones that std/path and std/files open.
cat > "$TMPDIR_TEST/path_names.omg" <<'EOF'
;;;omg
import "std/files" as files
import "std/list" as list
import "std/path" as path
alloc d := files.temp_dir()
make_dir(d + "/in")
for name in ["one", "one\\", "two\\three", "..\\up", "C:", "C:x", "\\"] { files.save(d + "/in/" + name, "of " + name) }
make_dir(d + "/in/a\\b")
files.save(d + "/in/a\\b/c\\", "deep")
alloc names := list.sort(read_dir(d + "/in"))
emit length(names)
for name in names {
    alloc p := path.join(d + "/in", name)
    if p != d + "/in/" + name { emit ["another path", p] }
    if path.basename(p) != name or path.dirname(p) != d + "/in" { emit ["taken apart", p] }
    if file_info(p).kind == "file" and read_file(p) != "of " + name { emit ["another file", p] }
}
files.copy(d + "/in", d + "/out")
emit [p[length(d):] for p in files.walk(d + "/out", true)] == [str_find(p, "/in") == 0 ? "/out" + p[3:] : p for p in [q[length(d):] for q in files.walk(d + "/in", true)]]
emit [p[length(d):] for p in files.matching(d + "/out", "*\\")]
files.remove_tree(d + "/in")
emit [file_exists(d + "/in"), length(read_dir(d + "/out"))]
files.remove_tree(d)
EOF
if [ -z "$OMG_WINDOWS" ]; then
    assert_every_path "files with \\ and : in their names" "$TMPDIR_TEST/path_names.omg" '8
true
["/out/\\", "/out/a\\b/c\\", "/out/one\\"]
[false, 8]' yes
fi

# A folder that is closed for this user. root may look into every one.
if [ "$(uname -s)" = Linux ] && [ "$(id -u)" != 0 ]; then
    cat > "$TMPDIR_TEST/closed.omg" <<'EOF'
;;;omg
import "std/files" as files
import "std/str" as str
alloc d := files.temp_dir()
for name in ["a", "closed", "z"] {
    make_dir(d + "/" + name)
    files.save(d + "/" + name + "/x.csv", "")
}
chmod(d + "/closed", 0)
proc short(paths) { return [str.replace(p, d + "/", "") for p in paths] }
emit short(files.matching(d, "*.csv"))
emit short(files.walk(d, true))
try { files.walk(d) } except e: FileError.Denied { emit str_find(e, "closed") > 0 }
try { files.walk(d + "/closed", true) } except e: FileError.Denied { emit "Denied" }
chmod(d + "/closed", 0o700)
files.remove_tree(d)
EOF
    assert_eq "files.matching leaves out closed folders, files.walk only when it is told to" "[\"a/x.csv\", \"z/x.csv\"]
[\"a\", \"a/x.csv\", \"closed\", \"z\", \"z/x.csv\"]
true
Denied" "$("$OMG_NATIVE" "$TMPDIR_TEST/closed.omg" 2>&1)"
fi

# A password as somebody types it, in a terminal: arrows and other keys that send
# several characters are not in it, and the question goes to the terminal also where
# the output goes into a file.
if [ "$(uname -s)" = Linux ] || [ "$(uname -s)" = Darwin ]; then
    cat > "$TMPDIR_TEST/secret_asks.omg" <<'EOF'
;;;omg
import "std/term" as term
emit [term.secret("Password:")]
EOF
    cat > "$TMPDIR_TEST/secret_types.omg" <<'EOF'
;;;omg
alloc [_, omg, way, program, out] := args
for keys in [["ab\x1b[Dc\r"], ["\x1b[3~x\x1bOPy\x1b[1;5C\r"], ["a", "\x1b", "[b\r"], ["\x1b[", "15", "~z\r"], ["\u{fc}\u{fc}\x7f\x1b[[An\r"], ["wrong\x15right\r"], ["\x04"]] {
    alloc h := pty_spawn(["sh", "-c", f"'{omg}' {way} '{program}' > '{out}'"])
    alloc seen := ""
    alloc end := clock_ms() + 20000
    proc more() {
        tcp_poll([h], [], 200)
        alloc text := pty_read(h)
        if text == false { return false }
        seen := seen + text
        return clock_ms() < end
    }
    loop str_find(seen, "Password: ") < 0 and more() { }
    for some in keys {
        pty_write(h, some)
        if length(keys) > 1 { sleep_ms(300) }
    }
    loop more() { }
    pty_close(h)
    emit read_file(out)[:-1] + " " + (seen == "Password: \r\n" ? "asked" : seen)
}
EOF
    for way in "" --vm; do
        assert_eq "term.secret takes keys as they are meant${way:+ ($way)}" "[\"abc\"] asked
[\"xy\"] asked
[\"a[b\"] asked
[\"z\"] asked
[\"ün\"] asked
[\"right\"] asked
[none] asked" "$("$OMG_NATIVE" "$TMPDIR_TEST/secret_types.omg" "$OMG_NATIVE" "$way" "$TMPDIR_TEST/secret_asks.omg" "$TMPDIR_TEST/secret_out" 2>&1)"
    done
fi

# A path as long as Linux takes: 4,095 bytes. It is relative, and with the
# current directory before it, it would be too long. macOS takes 1,023.
cat > "$TMPDIR_TEST/long_path.omg" <<'EOF'
;;;omg
import "std/files" as files
proc kind(f) {
    try { f() } except err { return err[0:str_find(err, ":")] }
    return "fine"
}
alloc part := list_join(list_repeat("d", 200), "")
alloc path := "long"
loop length(path) < 3800 { path := path + "/" + part }
make_dir(path)
alloc whole := path + "/" + list_join(list_repeat("f", 100), "")
whole := whole + "/"
loop length(whole) < 4095 - 100 { whole := whole + list_join(list_repeat("g", 100), "") + "/" }
make_dir(whole)
alloc name := whole + list_join(list_repeat("n", 4095 - length(whole)), "")
emit length(name)
alloc h := file_open(name, "w")
file_write(h, "here")
file_close(h)
emit [file_size(name), file_exists(name), read_file(name), file_info(name).kind]
file_rename(name, name[0:4094])
emit [file_exists(name), file_exists(name[0:4094]), length(read_dir(whole))]
emit kind(proc() { file_size(name + "x") })
file_remove(name[0:4094])
files.remove_tree("long")
emit file_exists("long")
EOF
if [ "$(uname)" = Linux ]; then
    mkdir -p "$TMPDIR_TEST/long_path"
    long_path_from="$PWD"
    cd "$TMPDIR_TEST/long_path" || exit 1
    assert_every_path "a relative path of 4,095 bytes" "$TMPDIR_TEST/long_path.omg" \
        "4095
[4, true, \"here\", \"file\"]
[false, true, 1]
FileError
false" yes
    cd "$long_path_from" || exit 1
fi

# A terminal has a size; a pipe, a file and nothing have none.
cat > "$TMPDIR_TEST/terminal_size.omg" <<'EOF'
;;;omg
emit [terminal_size(0), terminal_size(1), terminal_size(2)]
for bad in [proc() { terminal_size(3) }, proc() { terminal_size(-1) }, proc() { terminal_size(true) }] {
    try { bad() } except e { emit e[0:str_find(e, ":")] }
}
EOF
assert_every_path "terminal_size of what is no terminal" "$TMPDIR_TEST/terminal_size.omg" \
    "[none, none, none]
ValueError
ValueError
TypeError" yes </dev/null

# What cannot be read is not empty.
cat > "$TMPDIR_TEST/unread.omg" <<'EOF'
;;;omg
alloc d := args[1]
file_close(file_open(d + "/one", "w"))
for run in [proc() { return file_open(d, "r") }, proc() { return file_open(d, "rb") }, proc() { return read_file(d) },
    proc() { return file_read(file_open(d + "/one", "w")) }, proc() { return file_read(file_open(d + "/one", "ab"), 5) },
    proc() { return file_write(file_open(d + "/one", "r"), "x") }, proc() { return length(file_read(file_open(d + "/one", "rb"), 5)) }] {
    try { emit run() } except e { emit e[0:str_find(e, ":")] }
}
EOF
mkdir -p "$TMPDIR_TEST/unread"
assert_every_path "reading a directory, or a file opened to write, is an error" "$TMPDIR_TEST/unread.omg" \
    "FileError.WrongKind
FileError.WrongKind
FileError.WrongKind
ValueError
ValueError
ValueError
0" yes "$TMPDIR_TEST/unread"

# A path is a String and a handle an Int, and a directory that cannot be
# read or made is an error, not an empty answer.
cat > "$TMPDIR_TEST/file_kinds.omg" <<'EOF'
;;;omg
alloc d := args[1]
proc attempt(f) {
    try {
        return "" + f()
    } except err {
        return err[0:str_find(err, ":")]
    }
}
for name in ["read_file", "file_exists", "is_dir", "read_dir", "make_dir", "file_read", "file_close", "file_tell"] {
    emit [attempt(proc() { return call_builtin(name, [v]) }) for v in [none, 2.5, [1], {a: 1}]]
}
alloc h := file_open(d + "/kinds", "w")
emit [attempt(proc() { return file_seek(h, v) }) for v in [none, "0", 0]]
file_close(h)
emit attempt(proc() { return read_dir(d + "/nowhere") })
emit attempt(proc() { return make_dir(d + "/kinds/below") })
emit attempt(proc() { return make_dir(d + "/a/b/c") })
emit attempt(proc() { return make_dir(d + "/a/b/c") })
emit is_dir(d + "/a/b/c")
EOF
mkdir -p "$TMPDIR_TEST/file_kinds"
four_type_errors="[\"TypeError\", \"TypeError\", \"TypeError\", \"TypeError\"]"
assert_every_path "file builtins test the kinds of their arguments" "$TMPDIR_TEST/file_kinds.omg" \
    "$four_type_errors
$four_type_errors
$four_type_errors
$four_type_errors
$four_type_errors
$four_type_errors
$four_type_errors
$four_type_errors
[\"TypeError\", \"TypeError\", \"0\"]
FileError.NotFound
FileError.Exists
true
true
true" yes "$TMPDIR_TEST/file_kinds"

# The names in a directory come in order, however many there are.
cat > "$TMPDIR_TEST/many_names.omg" <<'EOF'
;;;omg
alloc d := args[1]
for n in [0, 1, 2, 3, 7, 300] {
    alloc x := 7
    for i in 0..n {
        x := x * 75 % 65537
        file_close(file_open(d + "/n" + x + (i % 3 == 0 ? "é" : ""), "w"))
    }
    alloc l := read_dir(d)
    alloc good := length(l) == n
    for i in 1..length(l) { if l[i - 1] >= l[i] { good := false } }
    emit good
    for name in l { file_remove(d + "/" + name) }
}
EOF
mkdir -p "$TMPDIR_TEST/many_names"
assert_every_path "read_dir sorts the names" "$TMPDIR_TEST/many_names.omg" \
    "true
true
true
true
true
true" yes "$TMPDIR_TEST/many_names"

# A full disk. Linux has a file that is one.
# (Git Bash on Windows has it too, but only for its own programs.)
if [ -c /dev/full ] && [ -z "$OMG_WINDOWS" ]; then
    cat > "$TMPDIR_TEST/full.omg" <<'EOF'
;;;omg
# C and JavaScript write when the file is closed, so the two are one.
proc lost(what, mode) {
    alloc h := file_open("/dev/full", mode)
    try { file_write(h, what) file_close(h) } except e { return e[0:str_find(e, ":")] }
    return "nothing was said"
}
emit [lost("text", "w"), lost([1, 2, 3], "wb"), lost(string_bytes("bytes"), "wb")]
alloc big := string_bytes(list_join(list_repeat("x", 200000), ""))
emit lost(big, "wb")
EOF
    assert_every_path "writing a file to a full disk is an error" "$TMPDIR_TEST/full.omg" \
        "[\"FileError.Full\", \"FileError.Full\", \"FileError.Full\"]
FileError.Full" yes
    cat > "$TMPDIR_TEST/full_out.omg" <<'EOF'
;;;omg
alloc said := file_open("/dev/stderr", "w")
for run in [proc() { emit "hello" }, proc() { print("hello") }, proc() { emit 12 }, proc() { emit [1, "a"] }] {
    try { run() file_write(said, "nothing ") } except e { file_write(said, e[0:str_find(e, ":")] + " ") }
}
emit "goodbye"
EOF
    full_out_check() {
        local label="$1" want="$2" out code
        shift 2
        out=$("$@" 2>&1 >/dev/full)
        code=$?
        case "$code $out" in
            "1 $want"*"FileError.Full: cannot write the output"*) pass "output that does not fit is an error ($label)" ;;
            *) fail "output that does not fit is an error ($label)" "exit code $code: $out" ;;
        esac
    }
    each="FileError.Full FileError.Full FileError.Full FileError.Full "
    full_out_check "interpreted" "$each" "$OMG_NATIVE" --vm "$TMPDIR_TEST/full_out.omg"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/full_out.omg" "$TMPDIR_TEST/full_out" >/dev/null 2>&1
    full_out_check "built" "$each" "$TMPDIR_TEST/full_out"
    if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != "c" ]; then
        "$OMG_NATIVE" --build "$TMPDIR_TEST/full_out.omg" "$TMPDIR_TEST/full_out_c" --target c >/dev/null 2>&1
        full_out_check "through C" "$each" "$TMPDIR_TEST/full_out_c"
    fi
    if command -v node >/dev/null 2>&1; then
        "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/full_out.omg" "$TMPDIR_TEST/full_out.js" >/dev/null 2>&1
        full_out_check "JavaScript" "$each" node "$TMPDIR_TEST/full_out.js"
    fi
fi
# A folder of another computer or device may take a file as a whole, and say only
# at the end that it did not. close_fails runs a program where close() does that.
if [ "$(uname -s)" = Linux ] && command -v cc >/dev/null 2>&1 &&
    cc -o "$TMPDIR_TEST/close_fails" tests/fixtures/files/close_fails.c 2>/dev/null &&
    "$TMPDIR_TEST/close_fails" /bin/true 2>/dev/null; then
    cat > "$TMPDIR_TEST/lost_at_close.omg" <<'EOF'
;;;omg
proc closed(path, mode) {
    alloc h := file_open(path, mode)
    if mode != "r" { file_write(h, "text") }
    alloc said := "closed"
    try { file_close(h) } except e { said := e[0:str_find(e, ":")] }
    try { file_close(h) } except e { return said + ", and gone" }
    return said + ", and still there"
}
emit closed(args[1], "w")
emit closed(args[1], "a")
EOF
    "$OMG_NATIVE" --build "$TMPDIR_TEST/lost_at_close.omg" "$TMPDIR_TEST/lost_at_close" >/dev/null 2>&1
    assert_eq "a file that is refused when it is closed is an error" "FileError.Damaged, and gone
FileError.Damaged, and gone" "$("$TMPDIR_TEST/close_fails" "$TMPDIR_TEST/lost_at_close" "$TMPDIR_TEST/lost.txt" 2>&1)"
    if [ "$(omg_default_target)" != "c" ]; then
        "$OMG_NATIVE" --build "$TMPDIR_TEST/lost_at_close.omg" "$TMPDIR_TEST/lost_at_close_c" --target c >/dev/null 2>&1
        assert_eq "... through C" "FileError.Damaged, and gone
FileError.Damaged, and gone" "$("$TMPDIR_TEST/close_fails" "$TMPDIR_TEST/lost_at_close_c" "$TMPDIR_TEST/lost.txt" 2>&1)"
    fi
else
    echo "  (files that are refused when they are closed skipped: it takes Linux and a C compiler)"
fi
# Nobody there to read, or no output at all: that is no error.
printf ';;;omg\nemit "hello"\nprint("hello")\n' > "$TMPDIR_TEST/no_out.omg"
"$OMG_NATIVE" --build "$TMPDIR_TEST/no_out.omg" "$TMPDIR_TEST/no_out" >/dev/null 2>&1
"$TMPDIR_TEST/no_out" >&- 2>/dev/null
assert_eq "a program without an output" 0 $?

# The mask of the permissions that new files get. Windows has none.
if [ -z "$OMG_WINDOWS" ]; then
    cat > "$TMPDIR_TEST/umask.omg" <<'EOF'
;;;omg
alloc path := args[1] + "/masked"
alloc before := umask(0o027)
emit [umask(), umask()]
file_close(file_open(path, "w"))
emit file_info(path).mode
emit umask(before)
emit umask() == before
file_remove(path)
for bad in [proc() { umask("a") }, proc() { umask(-1) }, proc() { umask(0o1000) }] {
    try { bad() } except e { emit e[0:str_find(e, ":")] }
}
EOF
    assert_every_path "umask sets the permissions of new files" "$TMPDIR_TEST/umask.omg" \
        "[23, 23]
416
23
true
TypeError
ValueError
ValueError" yes "$TMPDIR_TEST"
fi

# The order in which output and errors come out is kept as well.
cat > "$TMPDIR_TEST/own_streams.omg" <<'EOF'
;;;omg
alloc from := file_open("/dev/stdin", "rb")
alloc to := file_open("/dev/stdout", "w")
alloc errors := file_open("/dev/stderr", "wb")
emit "one"
file_write(to, "two\n")
emit "three"
file_write(errors, [111, 111, 112, 115, 10])
emit file_read(from, 3)
emit [bytes_to_string(file_read(from)), length(file_read(from))]
file_close(to)
emit "four"
try { file_open("/dev/stdout", "x") } except e { emit e[0:str_find(e, ":")] }
EOF
own_streams_check() {
    local label="$1"
    shift
    assert_eq "a program's own streams by name ($label)" "one
two
three
oops
[97, 98, 99]
[\"defg\", 0]
four
FileError.Exists" "$(printf 'abcdefg' | "$@" 2>&1 | tr -d '\r')"
}
own_streams_check "interpreted" "$OMG_NATIVE" --vm "$TMPDIR_TEST/own_streams.omg"
"$OMG_NATIVE" --build "$TMPDIR_TEST/own_streams.omg" "$TMPDIR_TEST/own_streams-built" >/dev/null 2>&1
own_streams_check "built" "$TMPDIR_TEST/own_streams-built"
if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != "c" ]; then
    "$OMG_NATIVE" --build "$TMPDIR_TEST/own_streams.omg" "$TMPDIR_TEST/own_streams-viac" --target c >/dev/null 2>&1
    own_streams_check "through C" "$TMPDIR_TEST/own_streams-viac"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/own_streams.omg" "$TMPDIR_TEST/own_streams.js" >/dev/null 2>&1
    own_streams_check "JavaScript" node "$TMPDIR_TEST/own_streams.js"
fi

section "Builtins: tcp_nonblocking / tcp_poll / tcp_peer / tcp_write(h, data, offset)"

# One program holds both ends of a connection, so the order of events
# is its own: nothing here depends on timing.
cat > "$TMPDIR_TEST/socket_poll.omg" <<'EOF'
;;;omg
alloc port := int(args[1])
alloc l := tcp_listen("127.0.0.1", port)
tcp_nonblocking(l, true)
emit tcp_accept(l) == false
emit tcp_poll([l], [], 0)
alloc c := tcp_connect("127.0.0.1", port)
emit length(tcp_poll([l], [], 2000)[0])
alloc s := tcp_accept(l)
emit s != false
emit tcp_peer(s)[0:10]
tcp_nonblocking(s, true)
emit tcp_read(s, 100) == false
emit length(tcp_poll([s], [], 50)[0])
emit length(tcp_poll([], [s], 1000)[1])
emit tcp_write(c, "hello")
emit length(tcp_poll([s], [], 2000)[0])
emit bytes_to_string(tcp_read(s, 100))
emit tcp_write(s, "abcdef", 2)
emit bytes_to_string(tcp_read(c, 100))
tcp_close(c)
emit length(tcp_poll([s], [], 2000)[0])
emit length(tcp_read(s, 100))
tcp_close(s)
tcp_close(l)
EOF
assert_every_path "a socket that does not block, and waiting on several" \
    "$TMPDIR_TEST/socket_poll.omg" \
    "true
[[], []]
1
true
127.0.0.1:
true
0
1
5
1
hello
4
cdef
1
0" no 19881

section "Builtins: byte lists through files and sockets"

# Raw bytes come back as byte lists, whichever builtin hands them over,
# and the builtins that write take a byte list or a list of numbers.
# is_bytes tells the two apart the only way a program can: a byte list
# will not hold 256.
cat > "$TMPDIR_TEST/bytes_files.omg" <<'EOF'
;;;omg
proc is_bytes(x) {
    alloc c := x[0:0]
    try {
        append(c, 256)
    } except e {
        return true
    }
    return false
}
alloc path := args[1]
alloc all := bytes_repeat(0, 256)
alloc i := 0
loop i < 256 {
    all[i] := i
    i := i + 1
}
alloc h := file_open(path, "wb")
file_write(h, all)
file_write(h, [255, 0, 128])
file_write(h, all[10:13])
file_write(h, to_bytes("né"))
file_close(h)
emit file_size(path)
h := file_open(path, "rb")
alloc got := file_read(h)
file_close(h)
emit is_bytes(got)
emit length(got)
emit got[0:256] == all
emit got[256:]
emit bytes_to_string(got[262:])
h := file_open(path, "rb")
alloc piece := file_read(h, 4)
emit is_bytes(piece)
emit piece
emit length(file_read(h))
emit file_read(h) == []
emit is_bytes(file_read(h, 10))
file_close(h)
h := file_open(path, "r")
emit is_bytes(string_bytes(file_read(h, 3)))
file_close(h)
# A list with a number that is no byte is refused, and so is text.
h := file_open(path, "wb")
try {
    file_write(h, [1, 2, 300])
} except e {
    emit "refused 300"
}
try {
    file_write(h, [1, "2"])
} except e {
    emit "refused a string in the list"
}
file_close(h)
EOF
assert_every_path "byte lists to a file and back" \
    "$TMPDIR_TEST/bytes_files.omg" \
    "265
true
265
true
[255, 0, 128, 10, 11, 12, 110, 195, 169]
né
true
[0, 1, 2, 3]
261
true
true
true
refused 300
refused a string in the list" yes "$TMPDIR_TEST/bytes_files.bin"

cat > "$TMPDIR_TEST/bytes_sockets.omg" <<'EOF'
;;;omg
proc is_bytes(x) {
    alloc c := x[0:0]
    try {
        append(c, 256)
    } except e {
        return true
    }
    return false
}
alloc port := int(args[1])
alloc l := tcp_listen("127.0.0.1", port)
alloc c := tcp_connect("127.0.0.1", port)
alloc s := tcp_accept(l)
emit tcp_write(c, to_bytes([0, 255, 7]))
alloc got := tcp_read(s, 100)
emit is_bytes(got)
emit got
emit tcp_write(s, [9, 8, 7, 6], 1)
emit tcp_read(c, 100)
emit tcp_write(s, to_bytes("abcdef"), 4)
emit bytes_to_string(tcp_read(c, 100))
# What was read goes straight back out, with a piece of it added on.
got := got + got[1:2]
emit tcp_write(s, got)
emit tcp_read(c, 100)
tcp_close(c)
alloc end := tcp_read(s, 100)
emit is_bytes(end)
emit end == []
tcp_close(s)
tcp_close(l)
EOF
assert_every_path "byte lists over a socket" \
    "$TMPDIR_TEST/bytes_sockets.omg" \
    "3
true
[0, 255, 7]
3
[8, 7, 6]
2
ef
4
[0, 255, 7, 255]
true
true" no 19882

# interrupted() counts requests to stop instead of letting them end the
# program. Not on Windows, where Git Bash's kill ends a native program
# outright rather than sending it anything.
if [ -z "$OMG_WINDOWS" ]; then
    cat > "$TMPDIR_TEST/interrupted.omg" <<'EOF'
;;;omg
emit interrupted()
emit "ready"
alloc n := 0
loop interrupted() == 0 and n < 100 {
    tcp_poll([], [], 100)
    n := n + 1
}
emit interrupted()
EOF
    interrupted_check() {
        local label="$1" tries=0 pid
        shift
        : > "$TMPDIR_TEST/interrupted.out"
        "$@" > "$TMPDIR_TEST/interrupted.out" 2>&1 &
        pid=$!
        while [ $tries -lt 50 ] && ! grep -q ready "$TMPDIR_TEST/interrupted.out" 2>/dev/null; do
            sleep 0.1
            tries=$((tries + 1))
        done
        kill -TERM "$pid" 2>/dev/null
        wait "$pid" 2>/dev/null
        assert_eq "interrupted() counts a request to stop, and tcp_poll wakes for it ($label)" "0
ready
1" "$(cat "$TMPDIR_TEST/interrupted.out")"
    }
    interrupted_check "interpreted" "$OMG_NATIVE" --vm "$TMPDIR_TEST/interrupted.omg"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/interrupted.omg" "$TMPDIR_TEST/interrupted-built" >/dev/null 2>&1
    interrupted_check "built" "$TMPDIR_TEST/interrupted-built"
    if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != "c" ]; then
        "$OMG_NATIVE" --build "$TMPDIR_TEST/interrupted.omg" "$TMPDIR_TEST/interrupted-viac" --target c >/dev/null 2>&1
        interrupted_check "through C" "$TMPDIR_TEST/interrupted-viac"
    fi
fi

section "Builtins: env_get / file_remove / file_rename"

cat > "$TMPDIR_TEST/env_get_test.omg" <<'EOF'
;;;omg
proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}
emit env_get("OMG_TEST_ENV_VAR")
emit env_get("OMG_TEST_ENV_EMPTY") == ""
emit env_get("OMG_TEST_ENV_EMPTY") == none
emit env_get("OMG_TEST_ENV_UNSET") == none
emit env_get("") == none
emit env_get("OMG_TEST_ENV_VAR=foo") == none
emit env_get("OMG_TEST_ENV_VAR\0ignored") == none
emit call_builtin("env_get", ["OMG_TEST_ENV_VAR"])
emit call_builtin("env_get", ["OMG_TEST_ENV_UNSET"]) == none
try {
    env_get(123)
    emit "no-error"
} except err {
    emit err_kind(err)
}
EOF
export OMG_TEST_ENV_VAR="hello world"
export OMG_TEST_ENV_EMPTY=""
unset OMG_TEST_ENV_UNSET
assert_every_path "env_get reads set/empty/unset/invalid env vars and checks type" \
    "$TMPDIR_TEST/env_get_test.omg" \
    "hello world
true
false
true
true
true
true
hello world
true
TypeError" yes
unset OMG_TEST_ENV_VAR OMG_TEST_ENV_EMPTY

cat > "$TMPDIR_TEST/file_remove_test.omg" <<'EOF'
;;;omg
proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}
alloc p := args[1]
alloc dir := args[2]
alloc h := file_open(p, "w")
file_write(h, "temp")
file_close(h)
emit file_exists(p)
alloc r := file_remove(p)
emit r == none
emit file_exists(p)
# Removing a missing file is an error.
try {
    file_remove(p)
    emit "no-error"
} except err {
    emit err_kind(err)
}
# So is removing a directory.
make_dir(dir)
try {
    file_remove(dir)
    emit "no-error"
} except err {
    emit err_kind(err)
}
# An empty path and one with a zero byte name nothing.
try {
    file_remove("")
    emit "no-error"
} except err {
    emit err_kind(err)
}
try {
    file_remove(p + "\0x")
    emit "no-error"
} except err {
    emit err_kind(err)
}
# Non-string raises TypeError.
try {
    file_remove(42)
    emit "no-error"
} except err {
    emit err_kind(err)
}
# call_builtin path works too.
alloc h2 := file_open(p, "w")
file_write(h2, "via-cb")
file_close(h2)
emit call_builtin("file_remove", [p]) == none
emit file_exists(p)
EOF
assert_every_path "file_remove deletes files and rejects missing/dir/bad inputs" \
    "$TMPDIR_TEST/file_remove_test.omg" \
    "true
true
false
FileError.NotFound
FileError.WrongKind
FileError.NotFound
FileError.NotFound
TypeError
true
false" yes "$TMPDIR_TEST/rm_target.txt" "$TMPDIR_TEST/rm_subdir"

cat > "$TMPDIR_TEST/file_rename_test.omg" <<'EOF'
;;;omg
proc err_kind(e) {
    alloc i := str_find(e, ":")
    if i < 0 { return e }
    return e[0:i]
}
alloc a := args[1]
alloc b := args[2]
alloc c := args[3]
# Move a -> b.
alloc h := file_open(a, "w")
file_write(h, "first")
file_close(h)
alloc r1 := file_rename(a, b)
emit r1 == none
emit file_exists(a)
emit file_exists(b)
emit read_file(b)
# Overwrite an existing destination c cleanly (b -> c).
alloc hc := file_open(c, "w")
file_write(hc, "old-dest")
file_close(hc)
alloc r2 := file_rename(b, c)
emit r2 == none
emit file_exists(b)
emit file_exists(c)
emit read_file(c)
# Cleanup via call_builtin file_rename + file_remove.
emit call_builtin("file_rename", [c, a]) == none
emit read_file(a)
file_remove(a)
# Nothing to rename.
try {
    file_rename(a, b)
    emit "no-error"
} except err {
    emit err_kind(err)
}
# An empty path and one with a zero byte name nothing.
try {
    file_rename("", b)
    emit "no-error"
} except err {
    emit err_kind(err)
}
try {
    file_rename(a + "\0x", b)
    emit "no-error"
} except err {
    emit err_kind(err)
}
# Non-string raises TypeError.
try {
    file_rename(1, b)
    emit "no-error"
} except err {
    emit err_kind(err)
}
try {
    file_rename(a, 2)
    emit "no-error"
} except err {
    emit err_kind(err)
}
EOF
assert_every_path "file_rename moves/overwrites files and rejects bad inputs" \
    "$TMPDIR_TEST/file_rename_test.omg" \
    "true
false
true
first
true
false
true
first
true
first
FileError.NotFound
FileError.NotFound
FileError.NotFound
TypeError
TypeError" yes "$TMPDIR_TEST/mv_a.txt" "$TMPDIR_TEST/mv_b.txt" "$TMPDIR_TEST/mv_c.txt"

section "A line for the error output: cli.warn"

cat > "$TMPDIR_TEST/warn.omg" <<'EOF'
;;;omg
import "std/cli" as cli
cli.warn("warned: \u{e9}")
emit "went on"
EOF
assert_every_path "it comes there, and the program goes on" "$TMPDIR_TEST/warn.omg" "warned: é
went on" yes
assert_eq "it is not in the output" "went on" "$("$OMG_NATIVE" "$TMPDIR_TEST/warn.omg" 2>/dev/null | tr -d '\r')"
assert_eq "nobody sees it where the error output is closed, which is no mistake" "went on" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/warn.omg" 2>&- | tr -d '\r')"

section "Values inside lists are shown as they are written in a program"

# Random ones, of all kinds and with every character that needs care (decision 103).
"$OMG_NATIVE" tests/lists/shown.omg 500 1 "$TMPDIR_TEST/shown.omg"
assert_every_path "what is shown of 500 values is a program that has them" "$TMPDIR_TEST/shown.omg" \
    "$(cat "$TMPDIR_TEST/shown.omg.text")" yes

section "Builtins: system_authorities()"

# Certificates are put into the stores of the system and taken out again, so this runs only
# on machines of GitHub, which are thrown away afterwards. tests/conformance/authorities.omg looks at the
# form everywhere.
authority() {
    local name="$1" uses="$2"
    cat > "$AUTH/$name.cnf" <<EOF
[req]
prompt = no
distinguished_name = who
x509_extensions = what
[who]
CN = OMG test $name
[what]
basicConstraints = critical,CA:TRUE
subjectKeyIdentifier = hash
$uses
EOF
    openssl req -x509 -newkey rsa:2048 -nodes -days 2 -config "$AUTH/$name.cnf" -keyout "$AUTH/$name.key" \
        -out "$AUTH/$name.pem" 2> /dev/null && openssl x509 -in "$AUTH/$name.pem" -outform DER -out "$AUTH/$name.cer"
}

if [ "${RUNNER_ENVIRONMENT:-}" = github-hosted ] && { [ -n "$OMG_WINDOWS" ] || [ "$(uname -s)" = Darwin ]; }; then
    AUTH="$TMPDIR_TEST/authorities"
    mkdir -p "$AUTH"
    cat > "$AUTH/where.omg" <<'EOF'
;;;omg
alloc all := system_authorities()
proc within(certs, file) {
    alloc h := file_open(file, "rb")
    defer file_close(h)
    alloc want := file_read(h)
    for c in certs { if c == want { return true } }
    return false
}
for file in args[1:] {
    emit within(all.trusted, file) ? "trusted" : within(all.refused, file) ? "refused" : "neither"
}
EOF
    for name in plain servers clients denied; do
        case $name in
            servers) authority $name "extendedKeyUsage = serverAuth" ;;
            clients) authority $name "extendedKeyUsage = clientAuth" ;;
            *) authority $name "" ;;
        esac
    done
    none="neither
neither
neither
neither"
    in_store() { "$OMG_NATIVE" "$AUTH/where.omg" "$AUTH/plain.cer" "$AUTH/servers.cer" "$AUTH/clients.cer" "$AUTH/denied.cer" 2>&1; }
    [ "$(in_store)" = "$none" ] && pass "certificates that nobody has put into the system are not there" ||
        fail "certificates that nobody has put into the system are not there" "$(in_store)"
    : > "$AUTH/log"
    if [ -n "$OMG_WINDOWS" ]; then
        for name in plain servers clients; do certutil -f -addstore Root "$(cygpath -w "$AUTH/$name.cer")" >> "$AUTH/log" 2>&1; done
        certutil -f -addstore Disallowed "$(cygpath -w "$AUTH/denied.cer")" >> "$AUTH/log" 2>&1
        want="trusted
trusted
neither
refused"
    else
        keychain=/Library/Keychains/System.keychain
        # Without a person at the screen macOS asks nobody and says no.
        sudo security authorizationdb read com.apple.trust-settings.admin > "$AUTH/rule" 2>> "$AUTH/log"
        sudo security authorizationdb write com.apple.trust-settings.admin allow >> "$AUTH/log" 2>&1
        sudo security add-trusted-cert -d -r trustRoot -k $keychain "$AUTH/plain.cer" >> "$AUTH/log" 2>&1
        sudo security add-trusted-cert -d -r trustRoot -p ssl -k $keychain "$AUTH/servers.cer" >> "$AUTH/log" 2>&1
        sudo security add-trusted-cert -d -r trustRoot -p smime -k $keychain "$AUTH/clients.cer" >> "$AUTH/log" 2>&1
        sudo security add-trusted-cert -d -r deny -k $keychain "$AUTH/denied.cer" >> "$AUTH/log" 2>&1
        # One that merely lies in a keychain, and one that counts for a single server.
        authority lying ""
        authority one "extendedKeyUsage = serverAuth"
        sudo security add-certificates -k $keychain "$AUTH/lying.cer" >> "$AUTH/log" 2>&1
        sudo security add-trusted-cert -d -r trustRoot -p ssl -s one.example -k $keychain "$AUTH/one.cer" >> "$AUTH/log" 2>&1
        assert_stdout "a certificate that only lies in a keychain or counts for one server is not trusted" "neither
neither" "$OMG_NATIVE" "$AUTH/where.omg" "$AUTH/lying.cer" "$AUTH/one.cer"
        want="trusted
trusted
neither
refused"
    fi
    assert_every_path "what the administrator trusts for servers, trusts for something else and refuses" "$AUTH/where.omg" "$want" no \
        "$AUTH/plain.cer" "$AUTH/servers.cer" "$AUTH/clients.cer" "$AUTH/denied.cer"
    [ "$(in_store)" = "$want" ] || sed 's/^/      /' "$AUTH/log"
    if [ -n "$OMG_WINDOWS" ]; then
        for name in plain servers clients; do certutil -delstore Root "OMG test $name" >> "$AUTH/log" 2>&1; done
        certutil -delstore Disallowed "OMG test denied" >> "$AUTH/log" 2>&1
    else
        for name in plain servers clients denied lying one; do
            sudo security remove-trusted-cert -d "$AUTH/$name.cer" >> "$AUTH/log" 2>&1
            sudo security delete-certificate -c "OMG test $name" $keychain >> "$AUTH/log" 2>&1
        done
        [ ! -s "$AUTH/rule" ] || sudo security authorizationdb write com.apple.trust-settings.admin < "$AUTH/rule" >> "$AUTH/log" 2>&1
    fi
    [ "$(in_store)" = "$none" ] && pass "and when they are taken out, they are gone" ||
        fail "and when they are taken out, they are gone" "$(in_store)
$(tail -n 40 "$AUTH/log")"
fi

section "Every builtin can be called by its name"

# call_builtin is how the interpreter reaches them, and each runtime has a
# table of its own for it. What is missing there is missing in `omg --vm`
# where omg was built with that runtime.
assert_stdout "the compiler's builtins are in the tables of all three runtimes" "true" "$OMG_NATIVE" tests/lists/builtins.omg
