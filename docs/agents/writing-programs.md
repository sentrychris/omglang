# Writing programs in OMG

How to write, structure, run and check an OMG program. Read
[language.md](language.md) first for the rules; this page is about
putting them to work. Every code block here was run on the VM, as a
machine-code build, through C, and as JavaScript.

## Running and building

```sh
bin/omg --check prog.omg          # static-check names and module calls without running
bin/omg prog.omg a b              # run on the VM; args is [prog.omg, a, b]
bin/omg --build prog.omg prog     # one static executable, no runtime needed
./prog a b
bin/omg --build prog.omg prog.exe --target windows-x64   # cross-build
bin/omg --emit-js prog.omg prog.js && node prog.js a b   # JavaScript
```

The VM starts instantly and gives tracebacks with line numbers; use it
while writing. A built executable is what you ship, and it is much
faster: a loop of three million Int operations takes about 4 s on the
VM and about 11 ms built (about 0.4 s as JavaScript under node). Programs that use sockets, windows or sound do
not work as JavaScript.

## Shape of a program

Keep top-level code small: declare globals, define procs, call
`main()`. Code inside procs gets fresh variables per call, real tail
calls and closures that behave; top-level names are globals that every
proc shares and that cannot be declared twice.

```omg
;;;omg
# usage: omg main.omg FILE
import "helpers.omg" as h

proc main() {
    if length(args) < 2 {
        exit_with_error("usage: main FILE")
    }
    alloc lines := h.lines_of(args[1])
    if lines == false {
        exit_with_error("cannot read " + args[1])
    }
    alloc counts := {}
    for line in lines {
        for word in h.split(h.trim(line), " ") {
            if word != "" {
                if has_key(counts, word) {
                    counts[word] += 1
                } else {
                    counts[word] := 1
                }
            }
        }
    }
    alloc rows := []
    for w, n in counts {
        append(rows, {word: w, count: n})
    }
    alloc out := []
    for r in h.sort_by(rows, proc(a, b) { return a.count > b.count }) {
        append(out, f"{r.word}={r.count}")
    }
    emit list_join(out, ", ")
}

main()
```

## Helpers you will need

OMG has no string methods and no built-in `split` or `sort`
(`list_join` and `str_find` are built in). Copy what you need into a
`helpers.omg` beside your program (or import `tools/lib/lib.omg`,
which has `split_lines`, `trim`, `starts_with`, `contains`,
`sort_strings`, `parse_int` and a few more).

```omg
;;;omg
# split("a,b,,c", ",") -> ["a", "b", "", "c"]
proc split(s, sep) {
    alloc out := []
    alloc m := length(sep)
    alloc start := 0
    loop true {
        alloc pos := str_find(s, sep, start)
        if pos < 0 {
            append(out, s[start:])
            return out
        }
        append(out, s[start:pos])
        start := pos + m
    }
}

proc is_space(c) {
    return c == " " or c == "\t" or c == "\n" or c == "\r"
}

proc trim(s) {
    alloc a := 0
    alloc b := length(s)
    loop a < b and is_space(s[a]) {
        a += 1
    }
    loop b > a and is_space(s[b - 1]) {
        b -= 1
    }
    return s[a:b]
}

# Stable merge sort; less(a, b) says whether a goes before b.
proc sort_by(xs, less) {
    alloc n := length(xs)
    if n <= 1 {
        return xs[:]
    }
    alloc mid := n // 2
    alloc left := sort_by(xs[:mid], less)
    alloc right := sort_by(xs[mid:], less)
    alloc out := []
    alloc i := 0
    alloc j := 0
    loop i < length(left) and j < length(right) {
        if less(right[j], left[i]) {
            append(out, right[j])
            j += 1
        } else {
            append(out, left[i])
            i += 1
        }
    }
    loop i < length(left) {
        append(out, left[i])
        i += 1
    }
    loop j < length(right) {
        append(out, right[j])
        j += 1
    }
    return out
}

proc lines_of(path) {
    if not file_exists(path) {
        return false
    }
    return split(read_file(path), "\n")
}
```

A proc passed as an argument (`less` above — either a named proc or an
inline `proc(a, b) { ... }`) is called like any other. A top-level
proc of the calling file can be passed into a module.

## Building strings

`s := s + x` (or `s += x`) copies `s` each time, so a loop of them is
quadratic. For a single formatted string, use `f"..."` interpolation
(`f"{key}={val}"`); for joining many pieces, collect them with `append`
and join once in linear time with `list_join(parts, sep)`:

```omg
alloc parts := []
for i, name in ["ada", "grace", "linus"] {
    append(parts, f"{i}: {name}")
}
emit list_join(parts, ", ")    # 0: ada, 1: grace, 2: linus
```

For byte-level output, fill a byte list and convert once:

```omg
alloc buf := to_bytes([])
append(buf, 72)
append(buf, 105)
emit bytes_to_string(buf)      # Hi
```

For files, write pieces as they come (`file_write(h, piece)`) rather
than building one big string.

## Lists and records

- Grow with `append(xs, v)`, never `xs := xs + [v]`.
- Pre-size big tables: `list_repeat(0, n)` or `bytes_repeat(0, n)`,
  then write by index.
- A record is a dict: `{name: "x", size: 3}`, read with `r.name`.
- Remove from a list or byte list in place with `list_pop(xs)` (O(1)
  from the end), `list_pop(xs, i)`, or `list_truncate(xs, n)`. Remove
  a key from a dict in place with `dict_delete(d, k)` (preserves
  insertion order; returns `true` if removed, `false` if absent).
- Iterate dicts directly with `for k in d` or `for k, v in d`, and
  sequences with `for i, v in xs`.
- A 2D grid is a list of rows, or one flat list indexed `y * w + x`
  (faster).
- For binary data (files, sockets, pixels you will write out) use byte
  lists: they take one byte per element instead of sixteen.

## Objects

State in locals, methods as nested procs, a frozen dict returned. This
is how `tools/lib/http.omg` and most large programs are written.

```omg
proc make_counter(start) {
    alloc n := start
    proc inc() {
        n += 1
        return n
    }
    proc get() { return n }
    return freeze({inc: inc, get: get})
}

alloc c := make_counter(10)
c.inc()
emit c.get()       # 11
```

Declare every piece of state before the first nested proc. For a
single callback or simple closure, an inline `proc(x) { ... }`
expression avoids naming a helper.

## Errors

```omg
proc parse_port(text) {
    try {
        alloc p := int(text)
        if p < 1 or p > 65535 {
            raise("port out of range: " + text)
        }
        return p
    } except e {
        emit "bad port (" + e + ")"
        return false
    }
}
```

- Return `false` for expected failures, `raise` for real errors.
- To handle one kind only, test the prefix and re-raise the rest:
  `if e[:8] != "KeyError" { raise(e) }`. The re-raised error is a
  RuntimeError whose message starts with the old kind.

## Input and output

```omg
# every line of stdin
loop true {
    alloc line := stdin_readline()
    if line == false {
        break
    }
    emit "> " + line
}

# a binary file, whole
alloc h := file_open("in.bin", "rb")
alloc data := file_read(h)          # byte list
file_close(h)

# writing
alloc out := file_open("out.txt", "w")
file_write(out, "hello\n")
file_close(out)
```

Big files: `file_read(h, 65536)` in a loop until it returns an empty
value.

## Modules

- One file per area; `import "rel/path.omg" as name` at the top.
- Top-level procs and `alloc` values are exported. Make state a getter
  proc or a dict you mutate; plain reassigned globals are not seen by
  importers (snapshot at import).
- Unconditional, unreassigned, unshadowed top-level imports compile
  `name.proc(...)` (with matching arity) directly to `CALL`/`TCALL`
  with no dict-lookup overhead; only dynamic, reassigned, or shadowed
  aliases pay the dict-lookup cost.
- `tools/dev/omg-deps.omg` prints an import tree; `tools/dev/omg-fmt.omg`
  re-indents a file.

## Checking a program on every back end

Start with `bin/omg --check` to catch undefined names and static-module
export or arity mismatches before running. Behaviour should be
identical everywhere (exceptions in [known-issues.md](known-issues.md)).
This is what the repository's own tests do:

```sh
f=prog.omg
bin/omg --check "$f"
bin/omg "$f" > /tmp/vm.txt
bin/omg --build "$f" /tmp/prog && /tmp/prog > /tmp/x64.txt
bin/omg --emit-js "$f" /tmp/prog.js && node /tmp/prog.js > /tmp/js.txt
bin/omg --build "$f" /tmp/progc --target c && /tmp/progc > /tmp/c.txt   # needs cc
diff /tmp/vm.txt /tmp/x64.txt && diff /tmp/vm.txt /tmp/js.txt && diff /tmp/vm.txt /tmp/c.txt
```

Use `facts cond` for assertions inside the program.

## Speed

- Build it. A machine-code build runs number loops hundreds of times
  faster than the VM. The x86-64 back end compiles each proc twice and
  runs a fast version that assumes Ints, falling back when a guess is
  wrong; code inside procs benefits, top-level code does not. Put hot
  loops in procs.
- Ints are cheaper than Floats; byte lists cheaper than lists for
  bytes; direct calls (including static top-level import calls)
  cheaper than calls through a value or dynamic alias.
- `bytes_copy` moves runs of bytes without a loop.
- `time_ms()` around a section is the profiler you have.

## Programs worth reading

| File | Shows |
| ---- | ----- |
| `examples/higher_order.omg`, `examples/dictionaries.omg` | procs as values, dicts |
| `examples/stack_vm_and_asm.omg` | a small VM and assembler |
| `examples/games/*.omg` | raw-mode terminal input, a game loop |
| `tools/unix/*.omg` | command-line tools: args, files, stdin |
| `tools/json.omg`, `tools/md2html.omg` | parsing text |
| `tools/lib/http.omg` | the object pattern at scale, non-blocking sockets |
| `tools/db/` | a SQL parser and a paged file format |
| `tools/video/h264.omg` | heavy numeric code tuned for speed with byte lists |
| `src/compiler.omg` | a lexer, parser and code generator with no closures or `try` |
