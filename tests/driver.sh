#!/bin/bash
# Tests for the unified `omg` driver and its 5 invocation modes:
#   omg                      → REPL (covered separately in repl.sh)
#   omg <file.omg> [args]    → compile and run
#   omg <file.omgb> [args]   → run precompiled bytecode
#   omg --compile in out     → just compile
#   omg --build in [out]     → AOT to a native executable
# Plus error/help paths.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

# A small fixture that exercises emit, args, arithmetic, and proc
# definition all at once. Used across several modes below so we know
# the same source produces the same output through each entry point.
cat > "$TMPDIR_TEST/fixture.omg" <<'EOF'
;;;omg
proc square(x) { return x * x }
emit "args: " + args
emit "len: " + length(args)
emit "square(7) = " + square(7)
EOF

# === Mode 1: omg <file.omg> ============================================
section "Driver: omg <file.omg>"

expected="args: [\"$TMPDIR_TEST/fixture.omg\", \"foo\", \"bar\"]
len: 3
square(7) = 49"
assert_stdout "compile and run with forwarded args" "$expected" \
    "$OMG_NATIVE" "$TMPDIR_TEST/fixture.omg" foo bar

# args[0] should be the user-typed path, NOT a tempfile (that was the
# old subprocess-driver bug).
cat > "$TMPDIR_TEST/argv0.omg" <<'EOF'
;;;omg
emit args[0]
EOF
assert_stdout "args[0] = user-typed source path" \
    "$TMPDIR_TEST/argv0.omg" \
    "$OMG_NATIVE" "$TMPDIR_TEST/argv0.omg"

# Missing file → ModuleImportError, exit 1.
assert_exit_code "missing source file → exit 1" 1 \
    "$OMG_NATIVE" "/no/such/file.omg"

# === Mode 2: omg <file.omgb> ===========================================
section "Driver: omg <file.omgb>"

# Compile fixture once, then run via the bytecode path.
"$OMG_NATIVE" --compile "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture.omgb" >/dev/null
expected="args: [\"$TMPDIR_TEST/fixture.omgb\", \"x\", \"y\"]
len: 3
square(7) = 49"
assert_stdout "run precompiled bytecode" "$expected" \
    "$OMG_NATIVE" "$TMPDIR_TEST/fixture.omgb" x y

# === Machine code in memory, and omg --vm ==============================
section "Driver: omg --vm"

assert_stdout "--vm forwards arguments too" "args: [\"$TMPDIR_TEST/fixture.omg\", \"x\", \"y\"]
len: 3
square(7) = 49" \
    "$OMG_NATIVE" --vm "$TMPDIR_TEST/fixture.omg" x y
assert_stdout "--vm runs bytecode" "args: [\"$TMPDIR_TEST/fixture.omgb\", \"x\", \"y\"]
len: 3
square(7) = 49" \
    "$OMG_NATIVE" --vm "$TMPDIR_TEST/fixture.omgb" x y
assert_stdout "--vm -e runs a snippet" "42" "$OMG_NATIVE" --vm -e 'emit 6 * 7'
assert_exit_code "--vm with nothing to run → exit 1" 1 "$OMG_NATIVE" --vm

# Both ways print the same, end with the same code and name the same
# lines when an error is not caught.
cat > "$TMPDIR_TEST/ways.omg" <<'EOF'
;;;omg
proc inner(xs) {
    return xs[5]
}
emit [length(args), module_file == args[0], stdin_readline()]
proc outer() {
    alloc got := inner([1, 2])
    return got
}
emit outer()
EOF
for way in "" --vm; do
    ways_out=$(echo "from stdin" | "$OMG_NATIVE" $way "$TMPDIR_TEST/ways.omg" a b 2>"$TMPDIR_TEST/ways.err") && ways_rc=0 || ways_rc=$?
    assert_eq "omg ${way:-file.omg}: output, arguments and stdin" '[3, true, "from stdin"]' "$ways_out"
    assert_eq "omg ${way:-file.omg}: an uncaught error → exit 1" "1" "$ways_rc"
    assert_eq "omg ${way:-file.omg}: the traceback" "line 10, column 6, in <top-level>
line 7, column 18, in outer
line 3, column 14, in inner
IndexError" "$(tr -d '\r' < "$TMPDIR_TEST/ways.err" | sed -n 's/^  File .*, \(line .*\)/\1/p; s/^\(IndexError\):.*/\1/p')"
done

# Under each place is the line of the source: without what it is indented by, a
# tab as a space, cut where it is long but not inside a letter, and the line that
# is in the file now. A file that is gone has none.
{
    printf ';;;omg\r\nproc get(xs) {\r\n\t return xs[7]\t+ 1  # caf\303\251 \r\n}\r\n'
    printf 'proc wide(xs) { return get(xs) + 1 }   # 1'
    for ways_i in 1 2 3 4 5 6 7 8 9 10 11 12; do printf '\303\251\342\202\254\360\237\230\200x'; done
    printf '\nif args[1:] == ["gone"] { file_remove(args[0]) }\nif args[1:] == ["new"] {\n    alloc h := file_open(args[0], "w")\n    file_write(h, "\\n\\n  another line")\n    file_close(h)\n}\nemit wide([1])'
} > "$TMPDIR_TEST/lines.omg"
for way in "" --vm; do
    for ways_what in same new gone; do
        cp "$TMPDIR_TEST/lines.omg" "$TMPDIR_TEST/lines_now.omg"
        "$OMG_NATIVE" $way "$TMPDIR_TEST/lines_now.omg" $ways_what 2>&1 >/dev/null | tr -d '\r' | grep -v "^  File\|^Index" > "$TMPDIR_TEST/lines.$ways_what"
    done
    assert_eq "omg ${way:-file.omg}: the lines of the source are in it" "Traceback (most recent call last):
    emit wide([1])
         ^^^^
    proc wide(xs) { return get(xs) + 1 }   # 1é€😀xé€😀xé€😀xé€😀xé€😀xé€😀xé€😀xé€😀xé€😀xé€😀xé€😀xé€😀 ...
                           ^^^
    return xs[7] + 1  # café
             ^" "$(cat "$TMPDIR_TEST/lines.same")"
    assert_eq "omg ${way:-file.omg}: as they are in the file now" "Traceback (most recent call last):
    another line
             ^^^" "$(cat "$TMPDIR_TEST/lines.new")"
    assert_eq "omg ${way:-file.omg}: and none of a file that is gone" "Traceback (most recent call last):" "$(cat "$TMPDIR_TEST/lines.gone")"
done

# An error says what was probably meant: another key, or how it is written here.
# Machine code and the interpreter say the same. (Names: tests/syntax.sh.)
cat > "$TMPDIR_TEST/meant.omg" <<'EOF'
;;;omg
class Shape {
    proc init() { self.width := 1 }
    proc area() { return self.width }
}
alloc myList := [1, 2]
alloc text := "abc"
alloc ages := {ada: 36, bob: 41}
alloc shape := Shape()
alloc n := int(args[1])
if n == 1 { emit shape.widht }
if n == 2 { emit shape.aera() }
if n == 3 { emit ages.adda }
if n == 4 { emit ages["bbo"] }
if n == 5 { emit ages.keys() }
if n == 6 { myList.push(3) }
if n == 7 { emit text.length }
if n == 8 { emit text.nothing }
if n == 9 { emit ages.cleo }
if n == 10 { for x in 5 { emit x } }
if n == 11 { try { emit ages.adda } except e { panic(e) } }
if n == 12 { print(5) }
EOF
cat > "$TMPDIR_TEST/meant.expected" <<'EOF'
KeyError: Shape has no field or method 'widht' (did you mean 'width'?)
KeyError: Shape has no field or method 'aera' (did you mean 'area'?)
KeyError: Key 'adda' not found (did you mean 'ada'?)
KeyError: Key 'bbo' not found (did you mean 'bob'?)
KeyError: Key 'keys' not found (it is written dict_keys(d))
TypeError: a List has no field or method 'push' (it is written append(xs, value))
TypeError: a String has no field or method 'length' (it is written length(s))
TypeError: a String has no field or method 'nothing'
KeyError: Key 'cleo' not found
TypeError: an Int has no length and nothing to go through
RuntimeError: KeyError: Key 'adda' not found
TypeError: print() expects a string (emit writes any value)
EOF
"$OMG_NATIVE" --compile "$TMPDIR_TEST/meant.omg" "$TMPDIR_TEST/meant.omgb"
for way in "" --vm; do
    for meant_i in $(seq 12); do
        meant_what=$TMPDIR_TEST/meant.omg
        # In a program that is compiled for later the names have it as well.
        [ $((meant_i % 5)) = 0 ] && meant_what=$TMPDIR_TEST/meant.omgb
        "$OMG_NATIVE" $way "$meant_what" $meant_i 2>&1 >/dev/null | tail -n 1 | tr -d '\r'
    done > "$TMPDIR_TEST/meant.out"
    assert_eq "omg ${way:-file.omg}: errors say what was probably meant" "" "$(diff "$TMPDIR_TEST/meant.expected" "$TMPDIR_TEST/meant.out")"
done

# Where omg writes machine code, that is what it runs. The interpreter
# needs two seconds for this and machine code a hundredth of one, so the
# limit between them leaves room for a slow computer.
if [ "$(omg_default_target)" != c ]; then
    cat > "$TMPDIR_TEST/fast.omg" <<'EOF'
;;;omg
proc fib(n) {
    if n < 2 { return n }
    return fib(n - 1) + fib(n - 2)
}
alloc best := 1000000
for i in 0..3 {
    alloc t := time_ms()
    fib(30)
    alloc took := time_ms() - t
    if took < best { best := took }
}
emit best < 500 ? "machine code" : f"{best} ms"
EOF
    assert_stdout "omg file.omg runs machine code" "machine code" "$OMG_NATIVE" "$TMPDIR_TEST/fast.omg"

    # A program with megabytes of code finds a place too, although omg's own memory is then
    # large as well.
    {
        echo ";;;omg"
        sed -n "s,^import \"[./]*/src/,import \"$REPO_ROOT/src/,p" "$REPO_ROOT/tests/regression/several_programs.omg"
        sed 1d "$TMPDIR_TEST/fast.omg"
    } > "$TMPDIR_TEST/large.omg"
    assert_stdout "and so does a large one" "machine code" "$OMG_NATIVE" "$TMPDIR_TEST/large.omg"
fi

# What compiling needed is given back before the program starts. This one
# is a large program that says how much memory it has of its own, next to
# the most that the process ever had. It is a twentieth, for the machine code
# and the data; it was over three quarters when nothing was given back.
if omg_linux; then
    cat > "$TMPDIR_TEST/large.omg" <<EOF
;;;omg
import "std/str" as str
if length(args) > 5 {
    import "$REPO_ROOT/src/omg.omg" as big
}
# The kilobytes in a line like "VmHWM:     1234 kB".
proc line(name) {
    for l in str.split(read_file("/proc/self/status"), "\n") {
        if str.starts_with(l, name) { return int(str.trim(str.replace_all(l[length(name) + 1:], "kB", ""))) }
    }
}
alloc now := line("RssAnon")
alloc most := line("VmHWM")
emit now * 10 < most ? "small" : f"{now} of {most} kB"
EOF
    assert_stdout "the memory the compiler used is given back" "small" "$OMG_NATIVE" "$TMPDIR_TEST/large.omg"
fi

section "Driver: omg --profile"

# busy() has nearly all of the time, half of it in the runtime for has_key. It
# has to be busy for long enough: a sample may take 16 ms to come on Windows.
cat > "$TMPDIR_TEST/hot.omg" <<'EOF'
;;;omg
proc busy(n, d) {
    alloc hits := 0
    for i in 0..n {
        if has_key(d, i % 1000) { hits += 1 }
    }
    return hits
}
proc between(n) {
    alloc hits := busy(n, {"7": 1})
    return hits
}
emit args[1] + " " + between(30000000)
exit(3)
EOF
case "$(omg_default_target)" in
    linux-*|windows-*|macos-*)
        profile_out=$("$OMG_NATIVE" --profile --stacks "$TMPDIR_TEST/stacks.txt" "$TMPDIR_TEST/hot.omg" hello 2> "$TMPDIR_TEST/report.txt")
        profile_code=$?
        [ "$profile_code" = 3 ] || cat "$TMPDIR_TEST/report.txt"
        assert_eq "the program's output and exit code are its own" "3 hello 30000" "$profile_code $(printf '%s' "$profile_out" | tr -d '\r')"
        tr -d '\r' < "$TMPDIR_TEST/report.txt" > "$TMPDIR_TEST/report"
        # The busiest proc, its share, and the busiest line.
        assert_eq "the report names the busy proc and its line" "busy most, line 5" \
            "$(awk '/ self  with calls  proc$/ { getline; share = $1 + 0; name = $3 }
                    / self  line$/ { getline; n = split($2, at, ":"); line = at[n] }
                    END { print name, (share > 80 ? "most," : share), "line", line }' "$TMPDIR_TEST/report")"
        assert_contains "and what the runtime did for it" "has_key" "$(sed -n '/in the runtime, for/,$p' "$TMPDIR_TEST/report")"
        assert_contains "and the callers" "between" "$(sed -n '/by the time with calls/,/^$/p' "$TMPDIR_TEST/report")"
        assert_contains "--stacks writes the calls from the outermost on" "<top-level>;between;busy;has_key" "$(cat "$TMPDIR_TEST/stacks.txt")"
        # A sample from before the program itself, and a source that is gone.
        cat > "$TMPDIR_TEST/samples.omg" <<EOF
;;;omg
import "$REPO_ROOT/src/profile.omg" as profile
profile.read_map("S 1000 _start\nS 1100 omg:busy\nF gone.omg\nL 1000 0 1\nL 1100 0 5\nR 900\nB 1000\nE 2000")
proc sample(ns, at) {
    alloc b := []
    for v in [4, ns, at, 0] {
        for k in 0..8 { append(b, (v >> (8 * k)) & 255) }
    }
    return b
}
profile.take(sample(1000000, 1010) + sample(9000000, 1150))
for line in profile.report(10) { emit line }
EOF
        profile_out=$("$OMG_NATIVE" "$TMPDIR_TEST/samples.omg" 2>&1 | tr -d '\r')
        assert_contains "the start of the program can take time as well" "10.0%       10.0%  _start" "$profile_out"
        assert_contains "and the source need not be there any more" "90.0%  gone.omg:5" "$profile_out"
        printf ';;;omg\nemit (1\n' > "$TMPDIR_TEST/broken.omg"
        profile_out=$("$OMG_NATIVE" --profile "$TMPDIR_TEST/broken.omg" 2>&1)
        assert_eq "a program that does not compile has no report" "1 SyntaxError" "$? ${profile_out%%:*}"
        printf ';;;omg\nsleep_ms(400)\nemit "slept"\n' > "$TMPDIR_TEST/sleepy.omg"
        profile_out=$("$OMG_NATIVE" --profile "$TMPDIR_TEST/sleepy.omg" 2>&1)
        assert_eq "the waiting program exits normally" 0 "$?"
        assert_contains "a program that waits goes on waiting" "slept" "$profile_out"
        if [ -n "$OMG_WINDOWS" ]; then
            # The thread that looks was once ended while the program stood still
            # for it: one time in ten nobody was left to let it go on.
            printf ';;;omg\nalloc t := time_ms()\nloop time_ms() - t < 3 { }\n' > "$TMPDIR_TEST/soon.omg"
            profile_out=0
            for each in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do
                timeout 20 "$OMG_NATIVE" --profile "$TMPDIR_TEST/soon.omg" >/dev/null 2>&1 && profile_out=$((profile_out + 1))
            done
            assert_eq "a program that is watched comes to its end" 30 "$profile_out"
        fi
        ;;
    *)
        assert_contains "omg --profile says that it cannot be done here" "only for programs that run as machine code" \
            "$("$OMG_NATIVE" --profile "$TMPDIR_TEST/hot.omg" 2>&1)"
        ;;
esac

# === Mode 3: omg --compile =============================================
section "Driver: omg --compile"

assert_exit_code "--compile produces a .omgb file" 0 \
    "$OMG_NATIVE" --compile "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-c.omgb"
[ -f "$TMPDIR_TEST/fixture-c.omgb" ] && pass "--compile output exists" || \
    fail "--compile output missing"

# Compile twice → byte-identical (deterministic compiler).
"$OMG_NATIVE" --compile "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-c1.omgb"
"$OMG_NATIVE" --compile "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-c2.omgb"
if cmp -s "$TMPDIR_TEST/fixture-c1.omgb" "$TMPDIR_TEST/fixture-c2.omgb"; then
    pass "--compile is reproducible (byte-identical across runs)"
else
    fail "--compile is NOT reproducible"
fi


# Bad usage: missing args → exit 1.
assert_exit_code "--compile with no args → exit 1" 1 \
    "$OMG_NATIVE" --compile

# === Mode 4: omg --build ===============================================
section "Driver: omg --build"

# AOT-build the fixture and confirm the binary works.
assert_exit_code "--build succeeds" 0 \
    "$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-aot"
is_executable "$TMPDIR_TEST/fixture-aot" && pass "--build produces an executable" || \
    fail "--build output not executable"

# The AOT binary should produce the same output as the source. Its
# first argument is its own path, which Windows spells its own way
# (see assert_program_path), so that line is checked separately.
aot_out=$("$TMPDIR_TEST/fixture-aot" p q 2>/dev/null)
aot_self=$(printf '%s\n' "$aot_out" | sed -n '1s/^args: \["\(.*\)", "p", "q"\]$/\1/p' | sed 's/\\\\/\\/g')
assert_program_path "AOT binary sees its own path and arguments" \
    "$TMPDIR_TEST/fixture-aot" "$aot_self"
assert_eq "AOT binary produces correct output" \
    "len: 3
square(7) = 49" \
    "$(printf '%s\n' "$aot_out" | sed 1d)"

# AOT binary should be a real native executable (ELF on Linux, Mach-O
# on macOS, PE on Windows, where it is named fixture-aot.exe), not a
# shell script.
aot_file="$TMPDIR_TEST/fixture-aot"
[ -f "$aot_file.exe" ] && aot_file="$aot_file.exe"
file_output=$(file "$aot_file")
case "$file_output" in
    *ELF*|*Mach-O*|*PE32*) pass "AOT output is a native executable" ;;
    *) fail "AOT output is not a native executable" "got: $file_output" ;;
esac

# Default output path: input minus .omg.
"$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" >/dev/null 2>&1
is_executable "$TMPDIR_TEST/fixture" && pass "--build default output path" || \
    fail "--build default output path"

# === omg --build --target ==============================================
section "Driver: omg --build --target"

default_target=$(omg_default_target)
case "$default_target" in
    linux-*|windows-*|macos-*|c) pass "--help names the default target ($default_target)" ;;
    *) fail "--help names the default target" "got: '$default_target'" ;;
esac

# Machine code for either system, from whichever system this is.
"$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-lin" --target linux-x64 >/dev/null 2>&1
assert_eq "--target linux-x64 writes an ELF file" "7f454c46" "$(file_magic "$TMPDIR_TEST/fixture-lin")"
"$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-win" --target windows-x64 >/dev/null 2>&1
case "$(file_magic "$TMPDIR_TEST/fixture-win.exe")" in
    4d5a*) pass "--target windows-x64 writes a PE file and adds .exe" ;;
    *) fail "--target windows-x64 writes a PE file and adds .exe" ;;
esac

# Both can be loaded anywhere (ADR 40): the kind of an ELF file is 3, and the
# flags of a PE file have 0x60 in them and not that it cannot be moved.
bytes_at() { od -An -tx1 -j "$2" -N "$3" "$1" | tr -d ' \n'; }
assert_eq "an ELF file that can be loaded anywhere" "0300" "$(bytes_at "$TMPDIR_TEST/fixture-lin" 16 2)"
assert_eq "so can the PE file" "2200 6081" \
    "$(bytes_at "$TMPDIR_TEST/fixture-win.exe" 86 2) $(bytes_at "$TMPDIR_TEST/fixture-win.exe" 158 2)"
if omg_linux && [ -z "${OMG_NATIVE_WRAPPED:-}" ] && [ "$(cat /proc/sys/kernel/randomize_va_space 2>/dev/null)" = 2 ]; then
    cat > "$TMPDIR_TEST/where.omg" <<'EOF'
alloc maps := file_read(file_open("/proc/self/maps", "r"))
alloc end := str_find(maps, " r-xp ")
alloc start := end
loop start > 0 and maps[start - 1] != "\n" { start := start - 1 }
emit maps[start:end]
EOF
    "$OMG_NATIVE" --build "$TMPDIR_TEST/where.omg" "$TMPDIR_TEST/where" >/dev/null
    assert_eq "it is somewhere else each time" "3" \
        "$(for i in 1 2 3; do "$TMPDIR_TEST/where"; done | sort -u | wc -l | tr -d ' ')"
    assert_eq "and so is a program that omg runs" "3" \
        "$(for i in 1 2 3; do "$OMG_NATIVE" "$TMPDIR_TEST/where.omg"; done | sort -u | wc -l | tr -d ' ')"
fi
if [[ "$default_target" == windows-* ]]; then
    cat > "$TMPDIR_TEST/where.omg" <<'EOF'
alloc handle := ffi_sym(ffi_open("kernel32.dll"), "GetModuleHandleW")
emit ffi_call(handle, "i64:ptr", [none]) == 0x140000000
EOF
    assert_eq "Windows does not load it where the file says" "false" "$("$OMG_NATIVE" "$TMPDIR_TEST/where.omg" | tr -d '\r')"
fi

# A program that lives in its window: Windows opens no terminal for it.
subsystem() { bytes_at "$1.exe" 156 2; }
assert_eq "a Windows program is one for the console" "0300" "$(subsystem "$TMPDIR_TEST/fixture-win")"
"$OMG_NATIVE" --build --window "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-ui" --target windows-x64 >/dev/null 2>&1
assert_eq "with --window it is one with windows" "0200" "$(subsystem "$TMPDIR_TEST/fixture-ui")"
"$OMG_NATIVE" --build --window "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-ui" --target linux-x64 >/dev/null 2>&1
if cmp -s "$TMPDIR_TEST/fixture-lin" "$TMPDIR_TEST/fixture-ui"; then
    pass "--window changes nothing for Linux"
else
    fail "--window changes nothing for Linux"
fi
assert_contains "--window is not for the way through C" "not for --target c" \
    "$("$OMG_NATIVE" --build --window "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-ui" --target c 2>&1)"

# A picture for a program: resources in one for Windows, and NAME.app for macOS.
assert_eq "pictures of every kind are read and made smaller" "all passed" "$("$OMG_NATIVE" tests/icons/icons_test.omg 2>&1 | tr -d '\r' | grep -v "^ok: ")"
for target in windows-x64 windows-arm64; do
    "$OMG_NATIVE" --build --window "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/no-icon" --target $target >/dev/null 2>&1
    "$OMG_NATIVE" --build --window --icon tests/icons/rgba.png "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/icon" --target $target >/dev/null 2>&1
    assert_eq "--icon puts a picture into a program ($target)" "[16, 20, 24, 32, 40, 48, 64, 0]
all passed" "$("$OMG_NATIVE" tests/icons/icons_test.omg exe "$TMPDIR_TEST/icon.exe" "$TMPDIR_TEST/no-icon.exe" 2>&1 | tr -d '\r' | grep -v "^ok: ")"
done
"$OMG_NATIVE" --build --debug --icon tests/icons/two.ico "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/icon-debug" --target windows-x64 >/dev/null 2>&1
"$OMG_NATIVE" --build --debug "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/no-icon" --target windows-x64 >/dev/null 2>&1
assert_eq "and those of an .ico, also beside debug information" "[16, 0]
all passed" "$("$OMG_NATIVE" tests/icons/icons_test.omg exe "$TMPDIR_TEST/icon-debug.exe" "$TMPDIR_TEST/no-icon.exe" 2>&1 | tr -d '\r' | grep -v "^ok: ")"
assert_contains "a picture of another size is an error" "tests/icons/wide.png': a PNG has to be 256, 512 or 1024 pixels wide" \
    "$("$OMG_NATIVE" --build --icon tests/icons/wide.png "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/none" --target windows-x64 2>&1)"
assert_contains "a program for Linux has no picture" "a picture belongs into a program for Windows, or into NAME.app" \
    "$("$OMG_NATIVE" --build --icon tests/icons/rgba.png "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/none" --target linux-x64 2>&1)"
app="$TMPDIR_TEST/Tea & Cake.app"
for target in macos-arm64 macos-x64; do
    mkdir -p "$app/Contents/Resources/levels/en.lproj"
    echo "one" > "$app/Contents/Resources/levels/en.lproj/first & last.txt"
    "$OMG_NATIVE" --build --window --icon tests/icons/palette-512.png "$TMPDIR_TEST/fixture.omg" "$app/" --target $target >/dev/null 2>&1
    assert_eq "NAME.app is signed with all that is in it ($target)" "2 in Resources
all passed" "$("$OMG_NATIVE" tests/icons/icons_test.omg app "$app" 2>&1 | tr -d '\r' | grep -v "^ok: ")"
done
"$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$app" --target macos-x64 >/dev/null 2>&1
assert_eq "built once more without a picture, it has none" "0" "$(grep -c CFBundleIconFile "$app/Contents/Info.plist")"
sed 's/omg.Tea---Cake/org.example.tea/; s/<string>1.0</<string>2.5</' "$app/Contents/Info.plist" > "$TMPDIR_TEST/plist" && cp "$TMPDIR_TEST/plist" "$app/Contents/Info.plist"
"$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$app" --target macos-x64 >/dev/null 2>&1
assert_eq "an Info.plist that somebody has changed stays, and the signature has its name" "org.example.tea
2 in Resources
all passed" "$(cmp "$TMPDIR_TEST/plist" "$app/Contents/Info.plist" 2>&1; grep -a -o "org.example.tea" "$app/Contents/MacOS/Tea & Cake"; "$OMG_NATIVE" tests/icons/icons_test.omg app "$app" 2>&1 | tr -d '\r' | grep -v "^ok: ")"
if [ "$(uname -s)" = Darwin ]; then
    # Here there is somebody who knows better.
    "$OMG_NATIVE" --build --icon tests/icons/rgba.png "$TMPDIR_TEST/fixture.omg" "$app" >/dev/null 2>&1
    assert_eq "macOS takes the signature" "0" "$(codesign --verify --strict --deep "$app" >&2; echo $?)"
    assert_eq "and the program runs" "$("$OMG_NATIVE" "$TMPDIR_TEST/fixture.omg")" "$("$app/Contents/MacOS/Tea & Cake")"
    echo "two" > "$app/Contents/Resources/levels/en.lproj/first & last.txt"
    assert_eq "but not after a file in it has changed" "1" "$(codesign --verify --strict --deep "$app" 2>/dev/null; echo $?)"
fi
case "$(uname -s)" in MINGW*|MSYS*)
    # What Explorer shows for it: nothing in the corner, blue, white.
    assert_eq "Windows finds the picture" "0 FF2050C8 FFFFFFFF" "$(powershell -NoProfile -Command "Add-Type -AssemblyName System.Drawing; \$b = [System.Drawing.Icon]::ExtractAssociatedIcon('$(cygpath -w "$TMPDIR_TEST/icon-debug.exe")').ToBitmap(); '{0:X} {1:X} {2:X}' -f \$b.GetPixel(0, 0).A, \$b.GetPixel(4, 16).ToArgb(), \$b.GetPixel(16, 16).ToArgb()" | tr -d '\r')"
    # Not in Wine, which has no screen here.
    printf 'emit "to nobody"\nproc total(rows) {\n    return rows["price"]\n}\nemit total({})\n' > "$TMPDIR_TEST/fails.omg"
    "$OMG_NATIVE" --build --window "$TMPDIR_TEST/fails.omg" "$TMPDIR_TEST/fails" >/dev/null
    assert_eq "what it says about an error goes where its errors go" "KeyError: Key 'price' not found" \
        "$("$TMPDIR_TEST/fails" 2>&1 >/dev/null | tr -d '\r' | tail -n 1)"
    box=$(cd "$TMPDIR_TEST" && within 60 "$OMG_NATIVE" "$REPO_ROOT/tests/window/box.omg" fails.exe fails.exe 2>&1 | tr -d '\r' | tail -n 3)
    assert_eq "and into a box when nobody has them" "KeyError: Key 'price' not found

closed" "$box"
    "$OMG_NATIVE" --build --window tests/window/helper.omg "$TMPDIR_TEST/helper" >/dev/null
    "$OMG_NATIVE" --build tests/window/helper.omg "$TMPDIR_TEST/plain" >/dev/null
    assert_eq "a helper whose output it reads gets no terminal" "the helper has no terminal" "$("$TMPDIR_TEST/helper" "$TMPDIR_TEST/plain.exe" | tr -d '\r')"
    ;;
esac

# The same input gives the same bytes, wherever --target is written.
"$OMG_NATIVE" --build --target linux-x64 "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-lin2" >/dev/null 2>&1
if [ -s "$TMPDIR_TEST/fixture-lin" ] && cmp -s "$TMPDIR_TEST/fixture-lin" "$TMPDIR_TEST/fixture-lin2"; then
    pass "--build is reproducible (byte-identical across runs)"
else
    fail "--build is NOT reproducible"
fi

# Nothing else is started: the build works with an empty PATH.
if [ "$default_target" != c ] && [ -z "${OMG_NATIVE_WRAPPED:-}" ]; then
    if (PATH=/nonexistent "$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-nopath" >/dev/null 2>&1) \
        && is_executable "$TMPDIR_TEST/fixture-nopath"; then
        pass "--build needs no other program (empty PATH)"
    else
        fail "--build needs no other program (empty PATH)"
    fi
fi

# The route through a C compiler is still there when asked for.
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-viac" --target c >/dev/null 2>&1
    viac_out=$("$TMPDIR_TEST/fixture-viac" p q 2>/dev/null)
    assert_eq "--target c builds through the C compiler" \
        "len: 3
square(7) = 49" \
        "$(printf '%s\n' "$viac_out" | sed 1d)"
    if [ -z "${OMG_WINDOWS:-}" ]; then
        printf '#!/bin/sh\necho "$@" > "%s"\nexec "%s" "$@"\n' "$TMPDIR_TEST/cc-args" "$(omg_c_compiler)" > "$TMPDIR_TEST/my-cc"
        chmod +x "$TMPDIR_TEST/my-cc"
        CC="$TMPDIR_TEST/my-cc -DONE" CFLAGS=" -O0  -DTWO=2" "$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-mycc" --target c >/dev/null 2>&1
        assert_contains "CC and CFLAGS choose the compiler and its options" "-DONE -O3 -foptimize-sibling-calls -w -O0 -DTWO=2 /" "$(cat "$TMPDIR_TEST/cc-args" 2>/dev/null)"
        assert_contains "a CC that is not there is named" "no \`no-such-cc\` on PATH" \
            "$(CC=no-such-cc "$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-nocc" --target c 2>&1)"
    fi
else
    echo "  (--target c skipped: no C compiler installed)"
fi

bad_target=$("$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-bad" --target sparc 2>&1) && bad_target_rc=0 || bad_target_rc=$?
assert_contains "unknown --target is named in the error" "unknown target 'sparc'" "$bad_target"
assert_eq "unknown --target exits 1" "1" "$bad_target_rc"
assert_exit_code "--target with no name exits 1" 1 \
    "$OMG_NATIVE" --build "$TMPDIR_TEST/fixture.omg" --target

# === omg --build --many ================================================
section "Driver: omg --build --many"

MANY="$TMPDIR_TEST/many"
mkdir -p "$MANY/lib"
cat > "$MANY/lib/shared.omg" <<'EOF'
emit "shared begins"
alloc table := {one: 1, two: 2}
alloc calls := []
proc count(what) { append(calls, what) return length(calls) }
class Box { proc init(v) { self.v := v } proc get(times := 1, plus := 0) { return self.v * times + plus } }
EOF
cat > "$MANY/first.omg" <<'EOF'
defer emit label + " ends"
import "lib/shared.omg" as shared
alloc label := "first"
proc main() { return [label, shared.table["two"], shared.count(what: label), shared.Box(v: 6).get(plus: 1)] }
emit main() + args[1:]
EOF
cat > "$MANY/second.omg" <<'EOF'
alloc label := "second"
if length(args) > 0 {
    import "lib/own.omg" as own
    emit own.name
}
import "lib/shared.omg" as shared
proc late(_, now := none) { return now ?? after }
alloc by_name := late
try { emit late(1) } except err: UndefinedIdentError { emit "not yet" }
alloc after := [label, shared.count(label), length(args)]
emit by_name(1, now: after)
exit(3)
EOF
cat > "$MANY/third.omg" <<'EOF'
emit "third"
emit [1, 2][length(args) + 5]
EOF
cat > "$MANY/lib/own.omg" <<'EOF'
alloc name := "of the second"
emit "own begins"
EOF
printf '# a name and a file on each line\nfirst first.omg\n\n  second \t second.omg\nthird third.omg\r\n' > "$MANY/list"
# many_says HOW...: what each of the three programs says
many_says() {
    local name
    for name in first second third; do
        "$@" $name x 2>&1
        echo "exit $?"
    done | tr -d '\r'
}
many_wanted='shared begins
["first", 2, 1, 7, "x"]
first ends
exit 0
own begins
shared begins
of the second
not yet
["second", 1, 2]
exit 3
third
Traceback (most recent call last):
  File "third.omg", line 2, column 12, in <top-level>
IndexError: List index out of bounds!
exit 1'
"$OMG_NATIVE" --build --many "$MANY/list" "$MANY/all" >/dev/null 2>&1
# What a file imports in a block runs before that, and what others import, too, may
# run earlier than in a program of its own.
many_sorted() { many_says "$@" | sed 's/IndexError.*/IndexError/' | sort; }
many_wanted=$(sed 's/IndexError.*/IndexError/' <<< "$many_wanted" | sort)
assert_eq "each program in it does what it does, and nothing of the others" "$many_wanted" "$(many_sorted "$MANY/all")"
if [ -z "$OMG_WINDOWS" ] && [ -z "${OMG_NATIVE_WRAPPED:-}" ]; then
    ln -s all "$MANY/first"
    ln -s all "$MANY/second"
    assert_eq "a link to it is the program whose name that has" '["first", 2, 1, 7, "a"]' "$("$MANY/first" a | grep 7)"
    assert_eq "with the arguments it would have" '["second", 1, 1]' "$("$MANY/second" | tail -n 1)"
fi
# One of the programs is a file that another one imports.
printf 'lib lib/shared.omg\nsecond second.omg\n' > "$MANY/with-lib"
"$OMG_NATIVE" --build --many "$MANY/with-lib" "$MANY/two" >/dev/null 2>&1
assert_eq "a program can be what another one imports" "shared begins
[\"second\", 1, 1]" "$({ "$MANY/two" lib; "$MANY/two" second; } 2>&1 | tr -d '\r' | sed -n '1p;$p')"
assert_contains "without a name it says which there are" "first, second, third" "$("$MANY/all" 2>&1)"
assert_exit_code "and that is an error" 1 "$MANY/all" fourth
"$OMG_NATIVE" --build "$MANY/first.omg" "$MANY/one" >/dev/null 2>&1
many_size() { wc -c < "$1" 2>/dev/null || wc -c < "$1.exe"; }
# (Without that it would be three times as large as one of them. On ARM the parts of a file begin
# at every 64 KB, so it can be such a step larger.)
many_sizes=$(($(many_size "$MANY/one") * 2 - $(many_size "$MANY/all")))
# (Through C a program holds only what it uses of the runtime, so one alone is much smaller.)
if [ "$(omg_default_target)" != c ]; then
    [ $many_sizes -gt 0 ] && pass "what they share is in it once" || fail "what they share is in it once" "$many_sizes"
fi
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build --many "$MANY/list" "$MANY/viac" --target c >/dev/null 2>&1
    assert_eq "the same through a C compiler" "$many_wanted" "$(many_sorted "$MANY/viac")"
fi
many_error() {
    printf "$1" > "$MANY/bad"
    assert_contains "$2" "$3" "$("$OMG_NATIVE" --build --many "$MANY/bad" "$MANY/bad.out" 2>&1)"
}
many_error 'first first.omg\nfirst second.omg\n' "a name that comes twice" "line 2: there is another program with the name first"
many_error 'first\n' "a name without a file" "line 1: expected a name and the file"
many_error 'first none.omg\n' "a file that is not there" "line 1: there is no file"
many_error '# nothing\n' "a list with nothing in it" "names no program"
printf 'alloc x := (\n' > "$MANY/broken.omg"
many_error 'broken broken.omg\n' "a mistake in a program is shown where it is" "broken.omg"
assert_contains "no file to write is an error, not the list" "usage: omg --build --many" "$("$OMG_NATIVE" --build --many "$MANY/list" 2>&1)"
assert_eq "which is as it was" "first first.omg" "$(sed -n 2p "$MANY/list")"

# === Mode 5: --help / no args ==========================================
section "Driver: --help / unknown args"

# --help exits 0 and mentions the main modes.
help_out=$("$OMG_NATIVE" --help)
assert_contains "--help mentions REPL"      "REPL"      "$help_out"
assert_contains "--help mentions --eval"    "--eval"    "$help_out"
assert_contains "--help mentions --fmt"     "--fmt"     "$help_out"
assert_contains "--help mentions --test"    "--test"    "$help_out"
assert_contains "--help mentions --compile" "--compile" "$help_out"
assert_contains "--help mentions --check"   "--check"   "$help_out"
assert_contains "--help mentions --build"   "--build"   "$help_out"

assert_exit_code "--help exits 0" 0 "$OMG_NATIVE" --help
assert_exit_code "-h exits 0"     0 "$OMG_NATIVE" -h

# === Mode 5b: --doc =====================================================
section "Driver: omg --doc"
assert_eq "--doc: a proc of the library" 'list.take(xs: List, n: Int): List

  The first `n` items, or all if there are fewer.

      list.take([5, 6, 7, 8], 2)             # [5, 6]

  import "std/list" as list' "$("$OMG_NATIVE" --doc list.take)"
assert_eq "--doc: a builtin, a word and an operator" "abs(x)
return value
return
??  Nullish coalescing" "$({ "$OMG_NATIVE" --doc abs | head -1; "$OMG_NATIVE" --doc return | head -2; "$OMG_NATIVE" --doc '??' | head -1; } | tr -d '\r')"
cat > "$TMPDIR_TEST/doc_own.omg" <<'EOF'
;;;omg

# doc_own.omg: a module of somebody. With two sentences.

# How large it is. In metres.
proc size(of: String,
          more: Int := 1   # not less
          ): Int { return 1 }
proc silent(x) { return x }
# Nobody sees this one.
proc _own() { return 1 }

class Box extends Dict {
    # A box for so many things.
    proc init(many) { self.many := many }

    # Is it full?
    proc full() { return false }
}
EOF
sed -i '/^class Box/s/ extends Dict//' "$TMPDIR_TEST/doc_own.omg"
assert_eq "--doc: a file of one's own" 'import "doc_own.omg" as doc_own

  A module of somebody. With two sentences.

  size      How large it is.
  silent    silent(x)
  Box       A box for so many things.
  Box.full  Is it full?

omg --doc doc_own.omg size tells all about the first of them.
doc_own.size(of: String, more: Int := 1): Int

  How large it is. In metres.

  import "doc_own.omg" as doc_own        # line 6
doc_own.Box(many)

  A box for so many things.

  Box.full  Is it full?

  import "doc_own.omg" as doc_own        # line 13' "$(cd "$TMPDIR_TEST" && { "$OMG_NATIVE" --doc doc_own.omg; "$OMG_NATIVE" --doc doc_own.omg size; "$OMG_NATIVE" --doc doc_own.omg Box; } | tr -d '\r')"
assert_eq "--doc: one that is found by its last name" "random.shuffle(xs: List): List" "$("$OMG_NATIVE" --doc shuffle | head -1 | tr -d '\r')"
assert_contains "--doc: a word that is in several names" "list.sort_by" "$("$OMG_NATIVE" --doc sort)"
assert_contains "--doc: a word that is only in what is said" "crypto  Checksums, and proof" "$("$OMG_NATIVE" --doc checksum)"
assert_eq "--doc: what there is not" "omg --doc: nothing here is called 'qwertz'; 'omg --doc' lists all there is
omg --doc: nothing here is called 'substring' (a part is written x[2:5])
omg --doc: json has no 'load' (it is written json.parse(read_file(path)))
omg --doc: list has no 'tak' (did you mean 'list.take'?)
omg --doc: there is no file 'nowhere.omg'
1" "$(cd "$TMPDIR_TEST"; for one in qwertz substring json.load list.tak nowhere.omg; do "$OMG_NATIVE" --doc "$one" 2>&1 > /dev/null; rc=$?; done | tr -d '\r'; "$OMG_NATIVE" --doc qwertz > /dev/null 2>&1; echo $?)"
assert_contains "omg doc says how it is written" "did you mean 'omg --doc'?" "$("$OMG_NATIVE" doc 2>&1)"
# Everything in the library and in the language has something to say, and the list of all has all.
assert_eq "--doc knows all of the library and the language" "" "$("$OMG_NATIVE" -e 'import "src/doc.omg" as doc
import "src/compiler.omg" as cc
alloc [_, all] := doc.about([])
for name in cc.cc_builtins {
    if not doc.about([name])[0] { emit name }
    if " " + name + " " not in str_spaces(all) { emit "not in the list: " + name }
}
proc str_spaces(text) { return list_join([c == "\n" ? " " : c for c in text], "") + " " }
for name in cc.CC_STD {
    alloc [found, text] := doc.about([name])
    if not found or "\n  " + name + "  " not in all { emit name }
    for item in doc.read(cc.cc_resolve_import_path("std/" + name, "")).items {
        alloc [there, what] := doc.about([name + "." + item.name])
        if not there or length(what) < 20 { emit name + "." + item.name }
    }
}' 2>&1 | head -20)"

# Unknown file extension is rejected with a clear message.
unknown_out=$("$OMG_NATIVE" foo.txt 2>&1) && unknown_rc=0 || unknown_rc=$?
assert_contains "unknown extension reports type"  "unknown file type" "$unknown_out"
[ "$unknown_rc" != 0 ] && pass "unknown extension exits non-zero" || \
    fail "unknown extension should exit non-zero"

# What somebody types who does not know the options yet.
touch "$TMPDIR_TEST/hello.omg"
meant_out=$(cd "$TMPDIR_TEST" && for word in hello hello. help version run --helo --bild -c -x .; do
    "$OMG_NATIVE" "$word" 2>&1 && echo "exit code 0"
done)
assert_eq "omg hello, omg help, omg --helo: what was probably meant" "there is no file 'hello'; did you mean 'omg hello.omg'?
there is no file 'hello.'; did you mean 'omg hello.omg'?
there is no command 'help'; did you mean 'omg --help'?
there is no command 'version'; did you mean 'omg --version'?
there is no command 'run'; a program is run with 'omg <file.omg>'
there is no option '--helo'; did you mean 'omg --help'?
there is no option '--bild'; did you mean 'omg --build'?
there is no option '-c'; did you mean 'omg -e'?
there is no option '-x'; 'omg --help' lists them
'.' is a folder, not a program" "$(tr -d '\r' <<< "$meant_out")"

# A proc called main begins by itself in C, Go, Rust and Java.
main_said() {
    printf '%b' "$1" > "$TMPDIR_TEST/main_said.omg"
    "$OMG_NATIVE" ${2:-} "$TMPDIR_TEST/main_said.omg" 2>&1 | tr -d '\r'
}
MAIN_ALONE="omg: main() does not start by itself: call it below, in a line of its own"
assert_eq "a main that nobody calls" "$MAIN_ALONE" "$(main_said 'import "std/str" as str\nalloc n := 1\nproc main() { emit n }\n')"
assert_eq "the same with parameters, on the interpreter" "$MAIN_ALONE" "$(main_said 'proc main(args) { emit 1 }\nproc other() { }\n' --vm)"
assert_eq "a main that is called" "1" "$(main_said 'proc main() { emit 1 }\nmain()\n')"
assert_eq "a main that is called by another proc" "" "$(main_said 'proc main() { emit 1 }\nproc run() { main() }\n')"
assert_eq "a main in a program that does something" "2" "$(main_said 'proc main() { emit 1 }\nemit 2\n')"
assert_eq "it is said beside the output, not in it" "" "$(main_said 'proc main() { emit 1 }\n' > /dev/null; "$OMG_NATIVE" "$TMPDIR_TEST/main_said.omg" 2> /dev/null)"

# === Files that are not there ==========================================
section "Driver: a file that cannot be read or written"

# One line that says so, and no traceback through omg itself.
one_line() {
    local label="$1" expected="$2" out rc=0; shift 2
    out=$("$OMG_NATIVE" "$@" 2>&1) || rc=$?
    assert_eq "$label" "$expected, 1 line, 1" \
        "$(printf '%s\n' "$out" | sed -n 's/^\(omg: .*\)$/\1/p' | sed "s|'[^']*/not-there|'not-there|; s/': .*/'/" | tr -d '\r'), $(printf '%s\n' "$out" | wc -l | tr -d ' ') line, $rc"
}
NOT_THERE="$TMPDIR_TEST/not-there"
one_line "omg FILE"                "omg: cannot read 'not-there.omg'"   "$NOT_THERE.omg"
one_line "omg --vm FILE"           "omg: cannot read 'not-there.omg'"   --vm "$NOT_THERE.omg"
one_line "omg FILE.omgb"           "omg: cannot read 'not-there.omgb'"  "$NOT_THERE.omgb"
one_line "omg --check"             "omg: cannot read 'not-there.omg'"   --check "$NOT_THERE.omg"
one_line "omg --disasm"            "omg: cannot read 'not-there.omg'"   --disasm "$NOT_THERE.omg"
one_line "omg --build"             "omg: cannot read 'not-there.omg'"   --build "$NOT_THERE.omg" "$TMPDIR_TEST/never"
one_line "omg --compile"           "omg: cannot read 'not-there.omg'"   --compile "$NOT_THERE.omg" "$TMPDIR_TEST/never"
one_line "omg --build, no folder"  "omg: cannot write 'not-there/x.exe'" --build "$TMPDIR_TEST/fixture.omg" "$NOT_THERE/x.exe"
one_line "omg --compile, no folder" "omg: cannot write 'not-there/x'"   --compile "$TMPDIR_TEST/fixture.omg" "$NOT_THERE/x"
one_line "omg --emit-c, no folder" "omg: cannot write 'not-there/x'"    --emit-c "$TMPDIR_TEST/fixture.omg" "$NOT_THERE/x"
head -c 40 "$TMPDIR_TEST/fixture.omgb" > "$TMPDIR_TEST/cut.omgb"
assert_eq "a .omgb that was cut off" "cut.omgb' is damaged, or no bytecode that this omg knows" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/cut.omgb" 2>&1 | tr -d '\r' | sed "s|^omg: '.*/||")"
if [ -c /dev/full ] && [ -z "$OMG_WINDOWS" ]; then
    one_line "omg --build, disk full" "omg: cannot write '/dev/full'" --build "$TMPDIR_TEST/fixture.omg" /dev/full
fi

# A program that runs is built again, and an old one stays when the new one does not fit.
if [ -z "$OMG_WINDOWS" ]; then
    mkdir -p "$TMPDIR_TEST/anew"
    printf ';;;omg\nemit "old"\nstdin_read()\n' > "$TMPDIR_TEST/anew.omg"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/anew.omg" "$TMPDIR_TEST/anew/p" > /dev/null
    mkfifo "$TMPDIR_TEST/anew.in"
    "$TMPDIR_TEST/anew/p" < "$TMPDIR_TEST/anew.in" > "$TMPDIR_TEST/anew.out" &
    exec 9> "$TMPDIR_TEST/anew.in"
    printf ';;;omg\nemit "new"\n' > "$TMPDIR_TEST/anew.omg"
    ln -s anew/q "$TMPDIR_TEST/anew-link"
    ln -s p "$TMPDIR_TEST/anew/q"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/anew.omg" "$TMPDIR_TEST/anew-link" > /dev/null
    assert_eq "a link to it stays one" "anew/q p" "$(readlink "$TMPDIR_TEST/anew-link" "$TMPDIR_TEST/anew/q" | tr '\n' ' ' | sed 's/ $//')"
    rm "$TMPDIR_TEST/anew-link" "$TMPDIR_TEST/anew/q"
    assert_eq "a program that runs can be built again" "new" "$("$TMPDIR_TEST/anew/p" 2>&1)"
    exec 9>&-
    wait $!
    assert_eq "and goes on as it was" "0 old" "$? $(cat "$TMPDIR_TEST/anew.out")"
    (trap '' XFSZ; ulimit -f 4; "$OMG_NATIVE" --build "$REPO_ROOT/examples/hello_world.omg" "$TMPDIR_TEST/anew/p") > /dev/null 2>&1
    assert_eq "without room for the new one, the old one stays" "1 new p" "$? $("$TMPDIR_TEST/anew/p" 2>&1) $(ls -A "$TMPDIR_TEST/anew")"
    # What is no file is written, and is as it was otherwise.
    mkfifo -m 600 "$TMPDIR_TEST/anew.fifo"
    wc -c < "$TMPDIR_TEST/anew.fifo" > "$TMPDIR_TEST/anew.out" &
    "$OMG_NATIVE" --build "$TMPDIR_TEST/anew.omg" "$TMPDIR_TEST/anew.fifo" > /dev/null
    wait $!
    assert_eq "what is no file keeps its rights" "prw------- all" "$(ls -l "$TMPDIR_TEST/anew.fifo" | cut -c1-10) $([ "$(cat "$TMPDIR_TEST/anew.out")" -gt 10000 ] && echo all)"
fi

# Nothing goes over the program that it is made of.
printf ';;;omg\nemit "mine"\n' > "$TMPDIR_TEST/mine.omg"
cp "$TMPDIR_TEST/mine.omg" "$TMPDIR_TEST/mine.kept"
for how in --build "--build --target c" --compile --emit-c --emit-js; do
    mine=${how#--build}
    [ "$mine" = "$how" ] && mine=""
    out=$("$OMG_NATIVE" ${how%% *} "$TMPDIR_TEST/mine.omg" "$TMPDIR_TEST/../$(basename "$TMPDIR_TEST")/mine.omg" $mine 2>&1) && out="done: $out"
    assert_contains "omg $how does not go over its own source" "is the program itself, so the result needs another name" "$out"
done
assert_eq "which stays as it was" "" "$(cmp "$TMPDIR_TEST/mine.omg" "$TMPDIR_TEST/mine.kept" 2>&1)"

# === What a program that is made for later calls its files =============
section "Driver: a built program does not say where it was made"

# The same program in two folders that lie at different depths.
for place in ada-lovelace ada-lovelace/below; do
    mkdir -p "$TMPDIR_TEST/$place/app/parts" "$TMPDIR_TEST/$place/shared"
    cat > "$TMPDIR_TEST/$place/app/main.omg" <<'EOF'
import "parts/one.omg" as one
import "../shared/two.omg" as two
import "std/json.omg" as json
proc attempt(what) {
    try { what() } except e { emit "caught" }
}
attempt(proc() { return json.parse("[") })
one.go(two.fail)
EOF
    echo 'proc go(f) { return f([1]) }' > "$TMPDIR_TEST/$place/app/parts/one.omg"
    printf '\nproc fail(xs) { return xs[4] }\n' > "$TMPDIR_TEST/$place/shared/two.omg"
done
traced="main.omg 8
parts/one.omg 1
../shared/two.omg 2"
frames() { tr -d '\r' | sed -n 's/^  File "\(.*\)", line \([0-9]*\),.*/\1 \2/p'; }
made_twice() {
    local label="$1" out="$2" place; shift 2
    for place in ada-lovelace ada-lovelace/below; do
        (cd "$TMPDIR_TEST" && "$OMG_NATIVE" "$@" "$place/app/main.omg" "$TMPDIR_TEST/$place/$out" >/dev/null 2>&1)
    done
    if [ -s "$TMPDIR_TEST/ada-lovelace/$out" ] && cmp -s "$TMPDIR_TEST/ada-lovelace/$out" "$TMPDIR_TEST/ada-lovelace/below/$out"; then
        pass "$label: the same bytes from two folders"
    else
        fail "$label: the same bytes from two folders"
    fi
    if grep -a -q ada-lovelace "$TMPDIR_TEST/ada-lovelace/$out"; then
        fail "$label: and the folder is not in them"
    else
        pass "$label: and the folder is not in them"
    fi
}
for target in linux-x64 linux-arm64 macos-arm64 macos-x64 windows-x64 windows-arm64; do
    made_twice "$target" "main-$target.exe" --build --target "$target"
done
# A conditional jump of ARM reaches a megabyte. The beginning of this one, what is outside of its procs, is
# longer and has no other jump in it, behind which the compiler would find a place for a longer way.
awk 'BEGIN {
    print ";;;omg\nproc more(n) {\n    if n < 0 { return more(n + 2) }\n    return n + 1\n}\nalloc n := 0\nalloc all := []"
    for (i = 0; i < 3000; i++) { s = "all := ["; for (k = 0; k < 30; k++) s = s "n * " k ", "; print s "more(n)]" }
    print "emit f\"{length(all)} {all[29]} {all[30]}\"\nemit more(-1)"
}' > "$TMPDIR_TEST/long.omg"
for target in linux-arm64 macos-arm64 windows-arm64; do
    assert_eq "$target: a program that begins with more than a megabyte in one piece is built" "" \
        "$("$OMG_NATIVE" --build "$TMPDIR_TEST/long.omg" "$TMPDIR_TEST/long-$target" --target "$target" 2>&1 | grep -v '^built: ')"
    [ "$target" != "$default_target" ] ||
        assert_eq "$target: and runs" "31 0 1
2" "$("$TMPDIR_TEST/long-$target" 2>&1)"
done
made_twice "--compile" main.omgb --compile
made_twice "--emit-c"  main.c    --emit-c
made_twice "--emit-js" main.js   --emit-js
if [ "$default_target" != c ]; then
    assert_eq "its traceback names the files from its own" "$traced" \
        "$("$TMPDIR_TEST/ada-lovelace/main-$default_target.exe" 2>&1 >/dev/null | frames)"
fi
assert_eq "so does that of a .omgb" "$traced" "$("$OMG_NATIVE" "$TMPDIR_TEST/ada-lovelace/main.omgb" 2>&1 >/dev/null | frames)"
if command -v node >/dev/null 2>&1; then
    assert_eq "and in JavaScript" "$traced" "$(node "$TMPDIR_TEST/ada-lovelace/main.js" 2>&1 >/dev/null | frames)"
fi
if grep -a -q '^std/json.omg' <(tr '\0' '\n' < "$TMPDIR_TEST/ada-lovelace/main.js" | sed -n 's/^ *"\(std[^"]*\)".*/\1/p'); then
    pass "a module of std is std/NAME"
else
    fail "a module of std is std/NAME" "$(grep -a -m3 'json.omg' "$TMPDIR_TEST/ada-lovelace/main.js")"
fi
assert_eq "omg FILE names them by whole paths" "3" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/ada-lovelace/app/main.omg" 2>&1 >/dev/null | frames | grep -c "^/.*/ada-lovelace/\|^[A-Za-z]:/.*/ada-lovelace/")"

# === One stage at a time (--compile, --emit-c, --emit-js) ======
section "Driver: one stage at a time"

# --compile takes .omg → .omgb.
"$OMG_NATIVE" --compile "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-direct.omgb" >/dev/null
[ -f "$TMPDIR_TEST/fixture-direct.omgb" ] && pass "--compile produces .omgb" || \
    fail "--compile didn't produce output"

# `omg foo.omgb` runs the bytecode directly, with nothing written to disk.
expected_vm="args: [\"$TMPDIR_TEST/fixture-direct.omgb\", \"hi\"]
len: 2
square(7) = 49"
assert_stdout "omg runs .omgb in-process" "$expected_vm" \
    "$OMG_NATIVE" "$TMPDIR_TEST/fixture-direct.omgb" hi

# --emit-c turns .omgb → .c.
"$OMG_NATIVE" --emit-c "$TMPDIR_TEST/fixture-direct.omgb" "$TMPDIR_TEST/fixture-direct.c" >/dev/null
[ -f "$TMPDIR_TEST/fixture-direct.c" ] && pass "--emit-c produces .c" || \
    fail "--emit-c didn't produce output"

# The generated C should compile cleanly with the system C compiler,
# using the same link flags as `omg --build` (on Windows: gcc or clang,
# linked statically with Winsock).
emit_cc=$(omg_c_compiler)
emit_link="-lm"
if [ -n "$OMG_WINDOWS" ]; then
    emit_link="-static -lm -lws2_32"
fi
if [ -z "$emit_cc" ]; then
    echo "  (compiling the --emit-c output skipped: no C compiler installed)"
else
# shellcheck disable=SC2086
if "$emit_cc" -O2 -w "$TMPDIR_TEST/fixture-direct.c" -o "$TMPDIR_TEST/fixture-direct" $emit_link 2>/dev/null; then
    pass "--emit-c output compiles with cc"
else
    fail "--emit-c output failed to compile"
fi

# Nothing is called that no header declares: older compilers let that
# pass, and take what comes back for an int.
if out=$("$emit_cc" -fsyntax-only -Werror=implicit-function-declaration "$TMPDIR_TEST/fixture-direct.c" 2>&1); then
    pass "--emit-c output calls only what is declared"
else
    fail "--emit-c output calls only what is declared" "$out"
fi

# And the resulting binary runs correctly. Its own path is checked
# apart from the rest, as for the --build fixture above.
direct_out=$("$TMPDIR_TEST/fixture-direct" z 2>/dev/null)
direct_self=$(printf '%s\n' "$direct_out" | sed -n '1s/^args: \["\(.*\)", "z"\]$/\1/p' | sed 's/\\\\/\\/g')
assert_program_path "binary built from --emit-c output sees its own path" \
    "$TMPDIR_TEST/fixture-direct" "$direct_self"
assert_eq "binary built from --emit-c output runs" \
    "len: 2
square(7) = 49" \
    "$(printf '%s\n' "$direct_out" | sed 1d)"
fi

# --emit-c and --emit-js also take source directly, and give the same
# output as going through a .omgb first (only the first line, which
# names the input, differs).
"$OMG_NATIVE" --emit-c "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture-src.c" >/dev/null
if cmp -s <(tail -n +2 "$TMPDIR_TEST/fixture-direct.c") <(tail -n +2 "$TMPDIR_TEST/fixture-src.c"); then
    pass "--emit-c from .omg == --emit-c from .omgb"
else
    fail "--emit-c from .omg differs from --emit-c from .omgb"
fi

if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/fixture.omg" "$TMPDIR_TEST/fixture.js" >/dev/null
    # Under node the program's args[0] is the script path, like the
    # other backends; the fixture prints it, so compare the last line.
    js_last=$(node "$TMPDIR_TEST/fixture.js" q 2>&1 | tail -n 1)
    assert_eq "--emit-js output runs under node" "square(7) = 49" "$js_last"
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/fixture-direct.omgb" "$TMPDIR_TEST/fixture-bc.js" >/dev/null
    if cmp -s <(tail -n +2 "$TMPDIR_TEST/fixture.js") <(tail -n +2 "$TMPDIR_TEST/fixture-bc.js"); then
        pass "--emit-js from .omg == --emit-js from .omgb"
    else
        fail "--emit-js from .omg differs from --emit-js from .omgb"
    fi
fi

# A compile error stops --emit-c / --emit-js with the diagnostic alone.
printf ';;;omg\nemit [1 2]\n' > "$TMPDIR_TEST/bad-emit.omg"
bad_out=$("$OMG_NATIVE" --emit-c "$TMPDIR_TEST/bad-emit.omg" "$TMPDIR_TEST/bad-emit.c" 2>&1) && bad_rc=0 || bad_rc=$?
assert_contains "--emit-c reports a syntax error" "SyntaxError" "$bad_out"
[ "$bad_rc" != 0 ] && [ ! -f "$TMPDIR_TEST/bad-emit.c" ] && pass "--emit-c writes nothing on error" || \
    fail "--emit-c should fail and write nothing on a syntax error"
emit_usage=$("$OMG_NATIVE" --emit-js 2>&1) && eu_rc=0 || eu_rc=$?
assert_contains "--emit-js without arguments prints usage" "usage: omg --emit-js" "$emit_usage"

# --disasm reads a .omgb back and prints what --disasm of the source prints.
dis_src=$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/fixture.omg")
dis_bc=$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/fixture-direct.omgb")
assert_eq "--disasm of .omgb == --disasm of .omg" "$dis_src" "$dis_bc"

# The exact listing, including the operands that are easy to get wrong
# (false, 0, floats). This is the format the Rust runtime's
# disassembler set; the two matched line for line when it was frozen.
cat > "$TMPDIR_TEST/disasm.omg" <<'EOF'
;;;omg
proc half(x) { return x / 2.0 }
alloc off := false
alloc on := true
emit half(0)
EOF
"$OMG_NATIVE" --compile "$TMPDIR_TEST/disasm.omg" "$TMPDIR_TEST/disasm.omgb" >/dev/null
disasm_expected='# functions
FUNC half (x) @ 9
# code
0000  MakeFunc("half")
0001  PushBool(false)
0002  StoreLocal("off")
0003  PushBool(true)
0004  StoreLocal("on")
0005  PushInt(0)
0006  Call("half")
0007  Emit
0008  Halt
0009  Load("x")
0010  PushFloat(2.0)
0011  Div
0012  Ret'
assert_eq "--disasm of .omg prints the expected listing" \
    "$disasm_expected" "$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/disasm.omg" | tr -d '\r')"
assert_eq "--disasm of .omgb prints the expected listing" \
    "$disasm_expected" "$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/disasm.omgb" | tr -d '\r')"

# Arguments with names: the number of arguments has the number of the names above it (ADR 86).
cat > "$TMPDIR_TEST/named.omg" <<'EOF'
;;;omg
proc deep(n, half := n // 2, way := "down") {
    if n == 0 { return way }
    alloc next := deep
    return next(n - 1, way: way)
}
alloc start := deep
emit start(way: "up", n: 300000)
emit start(300000, way: "on")
EOF
"$OMG_NATIVE" --compile "$TMPDIR_TEST/named.omg" "$TMPDIR_TEST/named.omgb" >/dev/null
named_disasm=$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/named.omg" | tr -d '\r')
assert_contains "--disasm says which names a call has" 'CallValue(2, "way, n")' "$named_disasm"
assert_eq "also when it reads bytecode" "$named_disasm" "$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/named.omgb" | tr -d '\r')"
# A call at the end of a proc is one without stack, also where a default value is worked out on the way.
assert_eq "300,000 calls with names inside each other" "up
on" "$("$OMG_NATIVE" "$TMPDIR_TEST/named.omg" 2>&1 | tr -d '\r')"
assert_eq "and on the interpreter" "up
on" "$("$OMG_NATIVE" --vm "$TMPDIR_TEST/named.omg" 2>&1 | tr -d '\r')"

# === Static module calls in --disasm =====================================
section "Driver: static module calls"

cat > "$TMPDIR_TEST/smod.omg" <<'EOF'
;;;omg
proc add(a, b) { return a + b }
proc step(n) { return n - 1 }
EOF

cat > "$TMPDIR_TEST/smain.omg" <<'EOF'
;;;omg
import "smod.omg" as m
proc tail_step(n) { return m.step(n) }
emit m.add(2, 3)
emit tail_step(10)
EOF

static_disasm=$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/smain.omg" | tr -d '\r')
assert_contains "static import emits direct Call" 'Call("__mod_1__add")' "$static_disasm"
assert_contains "static import emits direct TailCall" 'TailCall("__mod_1__step")' "$static_disasm"

# Reassigned alias must NOT use direct Call/TailCall.
cat > "$TMPDIR_TEST/sre.omg" <<'EOF'
;;;omg
import "smod.omg" as m
m := {}
emit m.add(2, 3)
EOF
re_disasm=$("$OMG_NATIVE" --disasm "$TMPDIR_TEST/sre.omg" | tr -d '\r')
assert_contains "reassigned import looks the name up when it runs" 'CallMethod("add", 2)' "$re_disasm"
case "$re_disasm" in
    *'Call("__mod_1__add")'*) fail "reassigned import must not emit direct Call" "$re_disasm" ;;
    *) pass "reassigned import does not emit direct Call" ;;
esac

# === omg --check =========================================================
section "Driver: omg --check"

assert_exit_code "--check with no args → exit 1" 1 \
    "$OMG_NATIVE" --check

check_ok_out=$("$OMG_NATIVE" --check "$REPO_ROOT/examples/hello_world.omg" 2>&1) && check_ok_rc=0 || check_ok_rc=$?
assert_eq "--check passes on valid example" "0" "$check_ok_rc"
assert_eq "--check prints nothing on clean program" "" "$check_ok_out"

assert_exit_code "--check passes on src/omg.omg" 0 \
    "$OMG_NATIVE" --check "$REPO_ROOT/src/omg.omg"

# Undefined proc call in an untaken branch.
cat > "$TMPDIR_TEST/chk-undef-fn.omg" <<'EOF'
;;;omg
if false {
    typo_fn(1)
}
EOF
chk_out=$("$OMG_NATIVE" --check "$TMPDIR_TEST/chk-undef-fn.omg" 2>&1) && chk_rc=0 || chk_rc=$?
assert_eq "--check fails on undefined proc call" "1" "$chk_rc"
assert_contains "--check names undefined proc" "typo_fn" "$chk_out"
assert_contains "--check reports line of undefined proc" "line 3" "$chk_out"

# Undefined variable read and store.
cat > "$TMPDIR_TEST/chk-undef-var.omg" <<'EOF'
;;;omg
if false {
    emit ghost_read
    ghost_write := 5
}
EOF
chk_var_out=$("$OMG_NATIVE" --check "$TMPDIR_TEST/chk-undef-var.omg" 2>&1) && chk_var_rc=0 || chk_var_rc=$?
assert_eq "--check fails on undefined variable read/store" "1" "$chk_var_rc"
assert_contains "--check names undefined variable read" "ghost_read" "$chk_var_out"
assert_contains "--check names undefined variable store" "ghost_write" "$chk_var_out"

# The classes that types name: only a value of the type itself is tested when the
# program runs, so nothing else says that there is no Kat.
printf '%s\n' ';;;omg' 'class Cat { proc init() { self.name := "Tom" } }' \
    'proc f(a: [Kat], b: {Cat?}): [Cat | Dog] { return a }' 'alloc cats: [[Bird]] := []' \
    'emit [f, cats, proc(x: Cow?) { return x }]' > "$TMPDIR_TEST/chk-types.omg"
assert_eq "--check names undefined classes of types" "3 Kat (did you mean 'Cat'?), 3 Dog, 4 Bird, 5 Cow, " \
    "$("$OMG_NATIVE" --check "$TMPDIR_TEST/chk-types.omg" 2>&1 | tr -d '\r' | sed "s/^.*line \([0-9]*\): undefined identifier '\([A-Za-z]*\)'/\1 \2/" | tr '\n' ',' | sed 's/,/, /g')"

# Missing module export (call & bare attribute) and wrong module proc arity.
cat > "$TMPDIR_TEST/chk-mod-bad.omg" <<'EOF'
;;;omg
import "smod.omg" as m
if false {
    emit m.missing_fn(1)
    emit m.MISSING_CONST
    emit m.add(1, 2, 3)
}
EOF
chk_mod_out=$("$OMG_NATIVE" --check "$TMPDIR_TEST/chk-mod-bad.omg" 2>&1) && chk_mod_rc=0 || chk_mod_rc=$?
assert_eq "--check fails on missing export and wrong arity" "1" "$chk_mod_rc"
assert_contains "--check names missing export" "missing_fn" "$chk_mod_out"
assert_contains "--check names missing bare attribute export" "MISSING_CONST" "$chk_mod_out"
assert_contains "--check names wrong-arity module proc" "m.add" "$chk_mod_out"

# Syntax error in --check.
cat > "$TMPDIR_TEST/chk-syntax.omg" <<'EOF'
;;;omg
emit [1 2]
EOF
chk_syn_out=$("$OMG_NATIVE" --check "$TMPDIR_TEST/chk-syntax.omg" 2>&1) && chk_syn_rc=0 || chk_syn_rc=$?
assert_eq "--check fails on syntax error" "1" "$chk_syn_rc"
assert_contains "--check reports SyntaxError" "SyntaxError" "$chk_syn_out"

# An `except` for a kind that nothing raises, and that is nearly one that is.
cat > "$TMPDIR_TEST/chk-kinds.omg" <<'EOF'
;;;omg
proc load(path) {
    if path == "" { raise("ConfigError", "no path") }
    return read_file(path)
}
try {
    emit load("")
} except e: KeyEror | ConfigEror {
    emit e
} except e: ConfigError | IndexError | Unheard {
    emit e
} except e: FileError | FileError.NotFond | NetEror.Refused | Data | Dta {
    emit e
}
if false { raise("Data.Lost", "x") }
EOF
chk_kinds_out=$("$OMG_NATIVE" --check "$TMPDIR_TEST/chk-kinds.omg" 2>&1 | tr -d '\r') && true
assert_eq "--check names kinds of errors that are misspelt, and no others" \
    "line 8: nothing raises 'KeyEror': did you mean 'KeyError'?
line 8: nothing raises 'ConfigEror': did you mean 'ConfigError'?
line 12: nothing raises 'FileError.NotFond': did you mean 'FileError.NotFound'?
line 12: nothing raises 'NetEror.Refused': did you mean 'NetError.Refused'?
line 12: nothing raises 'Dta': did you mean 'Data'?" \
    "$(printf '%s\n' "$chk_kinds_out" | sed 's/^File "[^"]*", //')"
assert_exit_code "--check fails because of them" 1 \
    "$OMG_NATIVE" --check "$TMPDIR_TEST/chk-kinds.omg"
# A kind that is worked out comes from somewhere in the program.
cat > "$TMPDIR_TEST/chk-kinds2.omg" <<'EOF'
;;;omg
proc again(kind, why) { raise(kind + ".Lost", why) }
try { again("NetEror", "x") } except e: NetEror.Lost { emit e }
try { again("Data", "x") } except e: NetEror.Lost | ValueEror | TimeotError { emit e }
EOF
chk_kinds_out=$("$OMG_NATIVE" --check "$TMPDIR_TEST/chk-kinds2.omg" 2>&1 | tr -d '\r') && true
assert_eq "--check names them too when a kind is worked out, but none that a text begins with" \
    "line 4: nothing raises 'ValueEror': did you mean 'ValueError'?" \
    "$(printf '%s\n' "$chk_kinds_out" | sed 's/^File "[^"]*", //')"

# === omg -e / --eval =====================================================
section "Driver: omg -e / --eval"

assert_stdout "-e evaluates inline expression" "42" \
    "$OMG_NATIVE" -e 'emit 6 * 7'

eval_args_expected="<eval>
hello
world
3"
assert_stdout "--eval forwards args with <eval> as args[0]" "$eval_args_expected" \
    "$OMG_NATIVE" --eval 'emit args[0] emit args[1] emit args[2] emit length(args)' hello world

assert_exit_code "-e with no snippet → exit 1" 1 \
    "$OMG_NATIVE" -e

eval_syn_out=$("$OMG_NATIVE" -e 'emit [1 2]' 2>&1) && eval_syn_rc=0 || eval_syn_rc=$?
assert_eq "-e syntax error → exit 1" "1" "$eval_syn_rc"
assert_contains "-e reports SyntaxError" "SyntaxError" "$eval_syn_out"

eval_rt_out=$("$OMG_NATIVE" --eval 'emit 1 / 0' 2>&1) && eval_rt_rc=0 || eval_rt_rc=$?
assert_eq "--eval runtime error → exit 1" "1" "$eval_rt_rc"
assert_contains "--eval reports ZeroDivisionError" "ZeroDivisionError" "$eval_rt_out"

# === omg --fmt ===========================================================
section "Driver: omg --fmt"

assert_exit_code "--fmt with no files → exit 1" 1 \
    "$OMG_NATIVE" --fmt
assert_exit_code "--fmt with missing file → exit 1" 1 \
    "$OMG_NATIVE" --fmt "$TMPDIR_TEST/no-such-fmt.omg"

cat > "$TMPDIR_TEST/fmt-sample.omg" <<'EOF'
;;;omg
proc demo(x) {   
# comment with { brace
if x > 0 {
alloc multi := "line1   
  } kept verbatim
# still string"   
alloc interp := f"v={{ok}} {x + 1}"
return [multi, interp]
} elif x == 0 and
x < 1 or # a comment

(x == 9 and
x > 8) {
return ["zero", ""]
} else {
return ["neg", ""]
}
}
emit demo(5)


EOF

fmt_before_run=$("$OMG_NATIVE" "$TMPDIR_TEST/fmt-sample.omg")

fmt_chk1_out=$("$OMG_NATIVE" --fmt --check "$TMPDIR_TEST/fmt-sample.omg" 2>&1) && fmt_chk1_rc=0 || fmt_chk1_rc=$?
assert_eq "--fmt --check fails on unformatted file" "1" "$fmt_chk1_rc"
assert_contains "--fmt --check names unformatted file" "needs formatting:" "$fmt_chk1_out"

fmt_run_out=$("$OMG_NATIVE" --fmt "$TMPDIR_TEST/fmt-sample.omg" 2>&1) && fmt_run_rc=0 || fmt_run_rc=$?
assert_eq "--fmt formats file in place" "0" "$fmt_run_rc"
assert_contains "--fmt reports modified file" "formatted:" "$fmt_run_out"

fmt_chk2_out=$("$OMG_NATIVE" --fmt --check "$TMPDIR_TEST/fmt-sample.omg" 2>&1) && fmt_chk2_rc=0 || fmt_chk2_rc=$?
assert_eq "--fmt --check passes after formatting" "0" "$fmt_chk2_rc"
assert_eq "--fmt --check is quiet on clean file" "" "$fmt_chk2_out"

fmt_again_out=$("$OMG_NATIVE" --fmt "$TMPDIR_TEST/fmt-sample.omg" 2>&1) && fmt_again_rc=0 || fmt_again_rc=$?
assert_eq "--fmt is idempotent (exit 0)" "0" "$fmt_again_rc"
assert_eq "--fmt is quiet when already formatted" "" "$fmt_again_out"

fmt_lines=$(sed -n '/elif/,/return/p' "$TMPDIR_TEST/fmt-sample.omg")
assert_eq "--fmt indents what carries on an expression" \
"    } elif x == 0 and
        x < 1 or  # a comment

        (x == 9 and
            x > 8) {
        return [\"zero\", \"\"]" "$fmt_lines"

# A comment that goes on under one behind some code stays there.
cat > "$TMPDIR_TEST/fmt-notes.omg" <<'EOF'
;;;omg
proc f() {
  alloc d := ["é",   # "é
                     # and more
                     # of it
    1,          # one
              # nearly under it
  ]

                 # alone
  # of the next
  emit d
}
f()
EOF
"$OMG_NATIVE" --fmt "$TMPDIR_TEST/fmt-notes.omg" >/dev/null
"$OMG_NATIVE" --fmt "$TMPDIR_TEST/fmt-notes.omg"
assert_eq "--fmt keeps comments under comments" \
";;;omg
proc f() {
    alloc d := [\"é\",   # \"é
                       # and more
                       # of it
        1,          # one
                    # nearly under it
    ]

    # alone
    # of the next
    emit d
}
f()" "$(cat "$TMPDIR_TEST/fmt-notes.omg")"

fmt_after_run=$("$OMG_NATIVE" "$TMPDIR_TEST/fmt-sample.omg")
assert_eq "formatted file runs identically to original" "$fmt_before_run" "$fmt_after_run"

assert_exit_code "--fmt --check passes on its own source" 0 \
    "$OMG_NATIVE" --fmt --check "$REPO_ROOT/src/format.omg" "$REPO_ROOT/src/omg.omg"

# Spaces and empty lines, all files in a folder, and a program from stdin.
mkdir -p "$TMPDIR_TEST/fmt-folder/in/.hidden"
printf ';;;omg\r\nproc f( a,b ){\r\nreturn a+b\r\n}\r\n\r\n\r\n\r\nemit f(1 , 2)' > "$TMPDIR_TEST/fmt-folder/in/a.omg"
cp "$TMPDIR_TEST/fmt-folder/in/a.omg" "$TMPDIR_TEST/fmt-folder/in/.hidden/b.omg"
cp "$TMPDIR_TEST/fmt-folder/in/a.omg" "$TMPDIR_TEST/fmt-folder/in/c.txt"
fmt_folder_out=$("$OMG_NATIVE" --fmt "$TMPDIR_TEST/fmt-folder" 2>&1 | tr -d '\r')
assert_eq "--fmt of a folder names what it has changed" "formatted: $TMPDIR_TEST/fmt-folder/in/a.omg" "$fmt_folder_out"
fmt_wanted=";;;omg
proc f(a, b) {
    return a + b
}

emit f(1, 2)"
assert_eq "--fmt writes spaces, empty lines and ends of lines" "$fmt_wanted" "$(cat "$TMPDIR_TEST/fmt-folder/in/a.omg")"
assert_eq "--fmt - writes to stdout" "$fmt_wanted" "$("$OMG_NATIVE" --fmt - < "$TMPDIR_TEST/fmt-folder/in/c.txt" | tr -d '\r')"
fmt_in_out=$("$OMG_NATIVE" --fmt --check - < "$TMPDIR_TEST/fmt-folder/in/c.txt" 2>&1) && fmt_in_rc=0 || fmt_in_rc=$?
assert_eq "--fmt --check - only looks" "1 needs formatting: <stdin>" "$fmt_in_rc $(printf '%s' "$fmt_in_out" | tr -d '\r')"

# What is no program stays as it is; the others are done.
printf 'emit [1 2]\nemit   3\n' > "$TMPDIR_TEST/fmt-folder/in/a.omg"
printf 'emit   4\n' > "$TMPDIR_TEST/fmt-folder/in/d.omg"
fmt_bad_out=$("$OMG_NATIVE" --fmt "$TMPDIR_TEST/fmt-folder" 2>&1) && fmt_bad_rc=0 || fmt_bad_rc=$?
assert_eq "--fmt ends with 1 after a syntax error" "1" "$fmt_bad_rc"
assert_contains "--fmt shows the syntax error" "SyntaxError: Expected ']'" "$fmt_bad_out"
assert_eq "--fmt leaves the file alone and does the next" "emit [1 2]
emit   3
emit 4" "$(cat "$TMPDIR_TEST/fmt-folder/in/a.omg" "$TMPDIR_TEST/fmt-folder/in/d.omg")"

# === omg --test ==========================================================
section "Driver: omg --test"

mkdir -p "$TMPDIR_TEST/test_suite/sub" "$TMPDIR_TEST/test_suite/.git" "$TMPDIR_TEST/test_suite/empty"

# Non-test helper file (must be ignored by directory discovery).
cat > "$TMPDIR_TEST/test_suite/helper.omg" <<'EOF'
;;;omg
facts false
EOF

# File inside hidden directory (must be skipped).
cat > "$TMPDIR_TEST/test_suite/.git/ignored_test.omg" <<'EOF'
;;;omg
facts false
EOF

cat > "$TMPDIR_TEST/test_suite/math_test.omg" <<'EOF'
;;;omg
facts 2 + 2 == 4
EOF

cat > "$TMPDIR_TEST/test_suite/sub/nested_test.omg" <<'EOF'
;;;omg
facts 3 * 3 == 9
EOF

test_pass_out=$("$OMG_NATIVE" --test "$TMPDIR_TEST/test_suite" 2>&1) && test_pass_rc=0 || test_pass_rc=$?
assert_eq "--test exits 0 when all discovered tests pass" "0" "$test_pass_rc"
assert_contains "--test runs top-level *_test.omg" "math_test.omg" "$test_pass_out"
assert_contains "--test runs nested *_test.omg" "nested_test.omg" "$test_pass_out"
assert_contains "--test prints pass summary" "2 test(s): 2 passed, 0 failed" "$test_pass_out"

test_empty_out=$("$OMG_NATIVE" --test "$TMPDIR_TEST/test_suite/empty" 2>&1) && test_empty_rc=0 || test_empty_rc=$?
assert_eq "--test on empty dir exits 0" "0" "$test_empty_rc"
assert_contains "--test reports no test files found" "no test files found" "$test_empty_out"

test_single_out=$("$OMG_NATIVE" --test "$TMPDIR_TEST/test_suite/math_test.omg" 2>&1) && test_single_rc=0 || test_single_rc=$?
assert_eq "--test runs a single explicit file" "0" "$test_single_rc"
assert_contains "--test single file summary" "1 test(s): 1 passed, 0 failed" "$test_single_out"

cat > "$TMPDIR_TEST/test_suite/bad_test.omg" <<'EOF'
;;;omg
import "std/test" as test
alloc t := test.suite("bad")
t.eq(1, 2, "one equals two")
t.finish()
EOF

test_fail_out=$("$OMG_NATIVE" --test "$TMPDIR_TEST/test_suite" 2>&1) && test_fail_rc=0 || test_fail_rc=$?
assert_eq "--test exits 1 when a test fails" "1" "$test_fail_rc"
assert_contains "--test marks passing test PASS" "PASS" "$test_fail_out"
assert_contains "--test marks failing test FAIL" "FAIL" "$test_fail_out"
assert_contains "--test prints mixed summary" "3 test(s): 2 passed, 1 failed" "$test_fail_out"

# Procs whose names begin with test_ are tests, if nothing else in the file names them.
mkdir -p "$TMPDIR_TEST/test_procs"
cat > "$TMPDIR_TEST/test_procs/shop.omg" <<'EOF'
;;;omg
proc price(name) { return {tea: 3, cake: 5}[name] }
EOF
cat > "$TMPDIR_TEST/test_procs/shop_test.omg" <<'EOF'
;;;omg
import "std/test" as test
import "shop.omg" as shop
proc test_tea() { test.eq(shop.price("tea"), 3) }
proc test_cake() { test.eq(shop.price("cake"), 4) }
proc test_none() { shop.price("milk") }
proc test_away() { test.skip("not today") }
proc test_facts() { facts shop.price("tea") == 3 }
proc helper() { raise("nobody calls this") }
EOF
printf ';;;omg\nproc test_itself() { emit "once" }\ntest_itself()\n' > "$TMPDIR_TEST/test_procs/own_test.omg"
test_procs() {
    (cd "$TMPDIR_TEST/test_procs" && "$OMG_NATIVE" "$@" 2>&1; echo "exit code $?") |
        tr -d '\r' | sed -E -e 's/[0-9]+ ms/N ms/' -e 's/File ".*[\/\\]/File "/'
}
assert_eq "--test runs the procs whose names begin with test_" "once
  PASS  own_test.omg (N ms)
  FAIL  test_cake: expected 4, got 5
          File \"shop_test.omg\", line 5, column 25, in test_cake
            proc test_cake() { test.eq(shop.price(\"cake\"), 4) }
                                    ^^
  FAIL  test_none: KeyError: Key 'milk' not found
          File \"shop_test.omg\", line 6, column 25, in test_none
            proc test_none() { shop.price(\"milk\") }
                                    ^^^^^
          File \"shop.omg\", line 2, column 44, in price
            proc price(name) { return {tea: 3, cake: 5}[name] }
                                                       ^
  SKIP  test_away: not today
  FAIL  shop_test.omg (5 tests, N ms)
---
6 test(s): 3 passed, 2 failed, 1 skipped (N ms)
exit code 1" "$(test_procs --test)"
assert_eq "--test --only, with those that pass" "  ok    test_tea (N ms)
  PASS  shop_test.omg (1 test, N ms)
---
1 test(s): 1 passed, 0 failed (N ms)
exit code 0" "$(test_procs --test --only tea --all .)"
# In a folder with a `std` of its own the program that runs the tests takes that one.
mkdir -p "$TMPDIR_TEST/test_std" && cp -r std "$TMPDIR_TEST/test_std/std"
printf 'import "std/test" as test\nproc test_sum() { test.eq(1 + 1, 3) }\n' > "$TMPDIR_TEST/test_std/sum_test.omg"
assert_eq "--test names the places in the test, not those in the library" "1" \
    "$(cd "$TMPDIR_TEST/test_std" && "$OMG_NATIVE" --test sum_test.omg 2>&1 | grep -c 'File "')"
assert_contains "--test on the interpreter" "5 test(s): 2 passed, 2 failed, 1 skipped" "$(test_procs --vm --test shop_test.omg)"
cat > "$TMPDIR_TEST/test_procs/calls_test.omg" <<'EOF'
;;;omg
import "std/test" as test
proc test_login(name) { test.eq(length(name), 3) }
proc test_step() { emit "a step" }
proc test_ada() { test_login("Ada") }
proc test_all() { test_step() }
EOF
assert_eq "--test leaves alone what the file calls itself" "a step
  PASS  calls_test.omg (2 tests, N ms)
---
2 test(s): 2 passed, 0 failed (N ms)
exit code 0" "$(test_procs --test calls_test.omg)"
cat > "$TMPDIR_TEST/test_procs/ends_test.omg" <<'EOF'
;;;omg
import "std/test" as test
proc test_count() { test.eq(1, 2) }
proc test_usage() { exit(0) }
proc test_more() { emit "not reached" }
EOF
assert_eq "--test: a test that ends the program is not a pass" "  FAIL  test_count: expected 2, got 1
          File \"ends_test.omg\", line 3, column 26, in test_count
            proc test_count() { test.eq(1, 2) }
                                     ^^
  FAIL  test_usage: it ended the program, with exit code 0
        1 test after it did not run
  FAIL  ends_test.omg (2 tests, N ms)
---
2 test(s): 0 passed, 2 failed (N ms)
exit code 1" "$(test_procs --test ends_test.omg)"
printf ';;;omg\nimport "std/test" as test\nproc test_x() { test.eq(1, 1 }\n' > "$TMPDIR_TEST/test_procs/broken_test.omg"
assert_contains "--test on a file that is not written correctly" "FAIL  broken_test.omg (" "$(test_procs --test broken_test.omg)"

# A test that ends the program, or never ends, has failed, and it is said which one it was.
mkdir -p "$TMPDIR_TEST/test_ends"
cat > "$TMPDIR_TEST/test_ends/exit_test.omg" <<'EOF'
;;;omg
import "std/test" as test
proc test_fails() { test.check(false, "seen") }
proc test_exits() { exit(0) }
proc test_never_run() { test.eq(1, 2) }
EOF
printf ';;;omg\nproc test_one() { }\nexit(0)\n' > "$TMPDIR_TEST/test_ends/first_test.omg"
printf ';;;omg\nproc test_good() { }\nproc test_hangs() { loop true { } }\n' > "$TMPDIR_TEST/test_ends/hang_test.omg"
printf ';;;omg\nloop true { sleep_ms(10) }\n' > "$TMPDIR_TEST/test_ends/old_test.omg"
assert_eq "--test: a test that ends the program has failed, and one that never ends is stopped" "  FAIL  test_fails: this is not so: seen
  FAIL  test_exits: it ended the program, with exit code 0
        1 test after it did not run
  FAIL  exit_test.omg (2 tests, N ms)
  FAIL  first_test.omg: the program ended with exit code 0 before its tests began
  FAIL  first_test.omg (N ms)
  FAIL  test_hangs: it was not done after 1 s and was stopped (--timeout <seconds>)
  FAIL  hang_test.omg (2 tests, N ms)
  FAIL  old_test.omg: it was not done after 1 s and was stopped (--timeout <seconds>)
  FAIL  old_test.omg (N ms)
---
6 test(s): 1 passed, 5 failed (N ms)
exit code 1" "$(cd "$TMPDIR_TEST/test_ends" && "$OMG_NATIVE" --test --timeout 1 2>&1 | grep -v 'File "\|proc test_fails\|\^' |
    tr -d '\r' | sed -E 's/[0-9]+ ms/N ms/'; echo "exit code ${PIPESTATUS[0]}")"

# === omg --cover =========================================================
section "Driver: omg --cover"

mkdir -p "$TMPDIR_TEST/cover/parts" "$TMPDIR_TEST/cover/packages/other"
cat > "$TMPDIR_TEST/cover/parts/area.omg" <<'EOF'
;;;omg
proc area(shape, factor := 1) {
    if shape.kind == "circle" { return 3 * shape.r * shape.r }
    if shape.kind == "square" {
        defer emit "square"
        return shape.side * shape.side * factor
    }
    try {
        raise("ValueError", "no shape: " + shape.kind)
    } except e: KeyError {
        emit "never"
    }
}
class Counter {
    proc init() { self.n := 0 }
    proc more() {
        self.n += 1

        return self
    }
}
if false { emit "is not compiled" }
EOF
printf ';;;omg\nproc other() { return 1 }\nemit other()\n' > "$TMPDIR_TEST/cover/packages/other/other.omg"
cat > "$TMPDIR_TEST/cover/main.omg" <<'EOF'
;;;omg
import "parts/area.omg" as a
import "packages/other/other.omg" as other
import "std/str" as str
emit str.upper("a") + a.area({kind: "square", side: 3})
if length(args) > 1 { exit(int(args[1])) }
a.area({kind: "line"})
emit "not reached"
EOF
cat > "$TMPDIR_TEST/cover/area_test.omg" <<'EOF'
;;;omg
import "parts/area.omg" as a
import "std/test" as test
proc test_square() { test.eq(a.area({kind: "square", side: 3}), 9) }
proc test_line() { test.raises(proc() { a.area({kind: "line"}) }, "ValueError") }
EOF
printf ';;;omg\nimport "parts/area.omg" as a\nemit a.Counter().more().n\n' > "$TMPDIR_TEST/cover/more_test.omg"
cover_here() {
    (cd "$TMPDIR_TEST/cover" && "$OMG_NATIVE" "$@" 2>&1; echo "exit code $?") | tr -d '\r' | sed -E 's/[0-9]+ ms/N ms/'
}
cover_expected='1
square
A9
  ran  statements  file
  60%         3/5  main.omg
                   never ran: 7-8
  41%        5/12  parts/area.omg
                   never ran: 3:33, 8-19
  47%        8/17  all 2 files'
assert_eq "--cover says which statements never ran" "$cover_expected
exit code 5" "$(cover_here --cover main.omg 5)"
assert_eq "--cover on the interpreter" "$cover_expected
exit code 0" "$(cover_here --vm --cover main.omg 0)"
cover_out=$(cover_here --cover main.omg)
assert_contains "--cover of a program that an error ends" "ValueError: no shape: line" "$cover_out"
assert_contains "and what ran until then" "  58%        7/12  parts/area.omg" "$cover_out"
assert_eq "--test --cover adds up what all tests ran" "square
  PASS  area_test.omg (2 tests, N ms)
1
  PASS  more_test.omg (N ms)
---
3 test(s): 3 passed, 0 failed (N ms)

  ran  statements  file
  83%       10/12  parts/area.omg
                   never ran: 3:33, 11
omg --cover: 83 percent ran, and 90 were asked for
exit code 1" "$(cover_here --test --cover --at-least 90 --lcov lines.info)"
assert_eq "--lcov writes the lines for other programs" "DA:3,0 DA:4,1 DA:5,1 DA:6,1 DA:8,1 DA:9,1 DA:11,0 DA:15,1 DA:17,1 DA:19,1 DA:22,1 LF:11 LH:9 end_of_record" \
    "$(tr -d '\r' < "$TMPDIR_TEST/cover/lines.info" | grep -v '^SF:.*area.omg$' | tr '\n' ' ' | sed 's/ $//')"
# What the compiler makes of a `yield` and of loops is no statement of the program.
cat > "$TMPDIR_TEST/cover/generators.omg" <<'EOF'
;;;omg
proc up(n) {
    defer emit "over"
    for i in 0..n {
        if i > 5 { yield "many" }
        yield i
    }
    emit "all"
}
for x in up(9) {
    if x == 1 { break }
}
emit [y for y in up(1)] + [*up(0)]
emit 3 in up(2) or up(2).next()
EOF
assert_eq "--cover of a program with generators" "over
all
over
all
over
[0]
all
over
false
  ran  statements  file
  90%       10/11  generators.omg
                   never ran: 5:20
exit code 0" "$(cover_here --cover generators.omg)"
assert_contains "--cover --std tells of the library too" "/std/str.omg" "$(cover_here --cover --std main.omg 0 | tr '\\' '/')"
assert_eq "--cover of a program that does not compile has no report" "1 exit code 1" \
    "$(printf ';;;omg\nemit (1\n' > "$TMPDIR_TEST/cover/broken.omg"; cover_here --cover broken.omg | grep -c SyntaxError) $(cover_here --cover broken.omg | tail -n 1)"
assert_contains "--cover needs a program" "usage: omg --cover" "$(cover_here --cover --at-least)"

assert_exit_code "--test on missing path → exit 1" 1 \
    "$OMG_NATIVE" --test "$TMPDIR_TEST/no_such_test_dir"

# === The opcode tables agree =============================================
# compiler.omg writes opcodes, vm.omg dispatches on them, and
# bytecode.omg reads them back for the back ends. Each keeps its own
# copy of the table and of the format version (the reasons are in the
# files), so nothing but this check stops one of them drifting. The
# Rust runtime's unit tests used to do this job.
section "Driver: opcode tables"
opcode_table() {
    grep -E '^alloc (OP_[A-Z_0-9]+|BC_VERSION) +:=' "$1" \
        | tr -d '\r' | sed -E 's/ +/ /g; s/ *#.*$//' | sort
}
table_compiler=$(opcode_table "$REPO_ROOT/src/compiler.omg")
case "$table_compiler" in
    *"alloc BC_VERSION := "*"alloc OP_ADD := "*) pass "compiler.omg has an opcode table and a format version" ;;
    *) fail "compiler.omg has an opcode table and a format version" ;;
esac
assert_eq "vm.omg has the same opcodes and format version as compiler.omg" \
    "$table_compiler" "$(opcode_table "$REPO_ROOT/src/vm.omg")"
assert_eq "bytecode.omg has the same opcodes and format version as compiler.omg" \
    "$table_compiler" "$(opcode_table "$REPO_ROOT/src/bytecode.omg")"
