# std/io with pipes: input that comes while it is read, and a program that answers.

cat > "$TMPDIR_TEST/ask.omg" <<'EOF'
;;;omg
import "std/io" as io
alloc from := io.input()
alloc to := io.Writer("/dev/stdout")
to.line("name?")
to.flush()
alloc name := from.line()
to.line(f"hello {name}")
to.flush()
to.write(from.exactly(3))
to.line(f"|{from.text()}|{from.at}")
to.close()
EOF

# Whoever sends the name has to have seen the question.
library_ask() {
    local way="$1" said
    shift
    mkfifo "$TMPDIR_TEST/to-$way" "$TMPDIR_TEST/from-$way"
    "$@" < "$TMPDIR_TEST/to-$way" > "$TMPDIR_TEST/from-$way" 2>&1 &
    local pid=$! line
    exec 7> "$TMPDIR_TEST/to-$way" 8< "$TMPDIR_TEST/from-$way"
    read -r -t 20 line <&8
    said="$line"
    printf 'Ada\r\n' >&7
    read -r -t 20 line <&8
    said="$said/$line"
    printf 'abcdef' >&7
    exec 7>&-
    read -r -t 20 line <&8
    exec 8<&-
    wait "$pid"
    assert_eq "std/io, $way: question and answer" "name?/hello Ada/abc|def|11" "$said/$line"
}
# The pipes with names of Git's shell on Windows are none for other programs.
if [ -z "$OMG_WINDOWS" ]; then
    library_ask run "$OMG_NATIVE" "$TMPDIR_TEST/ask.omg"
    library_ask vm "$OMG_NATIVE" --vm "$TMPDIR_TEST/ask.omg"
    if command -v node >/dev/null 2>&1; then
        "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/ask.omg" "$TMPDIR_TEST/ask.js"
        library_ask js node "$TMPDIR_TEST/ask.js"
    fi
fi

# A pipe cannot be passed over without reading it.
cat > "$TMPDIR_TEST/skip.omg" <<'EOF'
;;;omg
import "std/io" as io
alloc r := io.input()
emit f"{r.skip(150000)} {bytes_to_string(r.exactly(2))} {r.skip(100000)} {r.at}"
EOF
assert_eq "std/io passes over what comes through a pipe" "150000 ab 49998 200000" \
    "$( (head -c 150000 /dev/zero; printf 'ab'; head -c 49998 /dev/zero) | "$OMG_NATIVE" "$TMPDIR_TEST/skip.omg" 2>&1 | tr -d '\r')"
assert_eq "and in the interpreter" "150000 ab 49998 200000" \
    "$( (head -c 150000 /dev/zero; printf 'ab'; head -c 49998 /dev/zero) | "$OMG_NATIVE" --vm "$TMPDIR_TEST/skip.omg" 2>&1 | tr -d '\r')"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/skip.omg" "$TMPDIR_TEST/skip.js"
    assert_eq "and as JavaScript" "150000 ab 49998 200000" \
        "$( (head -c 150000 /dev/zero; printf 'ab'; head -c 49998 /dev/zero) | node "$TMPDIR_TEST/skip.js" 2>&1 | tr -d '\r')"
fi

# The pipes of a program that this one starts (not in JavaScript, which cannot).
cat > "$TMPDIR_TEST/pipes.omg" <<'EOF'
;;;omg
import "std/io" as io
alloc p := process_start([args[1], args[2]], {stdin: "pipe", stdout: "pipe"})
alloc to := io.Writer(p.stdin)
alloc from := io.Reader(p.stdout)
emit from.line()
to.line("Bo")
to.flush()
emit from.line()
to.write("123456")
to.close()
emit from.line()
emit from.line()
from.close()
emit process_wait(p.process, 10000)
EOF
library_out=$("$OMG_NATIVE" "$TMPDIR_TEST/pipes.omg" "$OMG_NATIVE" "$TMPDIR_TEST/ask.omg" 2>&1 | tr -d '\r')
assert_eq "std/io: the pipes of a program" "name?
hello Bo
123|456|9
none
0" "$library_out"
