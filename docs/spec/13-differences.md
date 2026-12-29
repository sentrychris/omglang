# 13. What differs

A program can be run by `omg FILE` and as a built program (machine code), on the interpreter (`omg --vm FILE`), through C (`--target c`, `--emit-c`) and as JavaScript (`--emit-js`). It does the same in each of them, but for what stands on this page. Anything else that differs is a mistake; please report it.

The third column says what is to become of a difference: one that *stays* belongs to these rules, one that is *to be repaired* is a mistake that is known.

| What | Where | |
| ---- | ----- | - |
| [What the system can do](#differs) | JavaScript, through C, Windows, macOS | stays |
| [The text of an error](#differs) | everywhere | stays |
| [The last digit](#differs) of `sin`, `cos`, `tan`, `log`, `pow` and `**` | everywhere | stays, may become smaller |
| [Bytes that are no text](#differs) | JavaScript | stays |
| [How deep calls can go](#differs), calls at the end of a proc | everywhere, JavaScript | stays |
| [Paths of the program](#differs) | built programs, JavaScript | stays |
| [An output that takes no more](#differs) | JavaScript | to be repaired |

## Differs

**[differs.system]** A function that a way or a system does not have raises `Unsupported` of its group. In JavaScript these are the network, programs that go on beside this one (`process_start`, `fork` and what belongs to them), terminals of their own, shared memory, windows, sound and libraries in C. Through C there are no windows and no sound.
On the interpreter on Linux there are no libraries in C. What Windows and macOS lack stands with each function in [the reference](../agents/language.md#builtins).

```omg
;;;omg
proc has(f) {
    try { f() } except _: NetError.Unsupported { return "not here" }
    return "here"
}
alloc answer := has(proc() { tcp_close(tcp_listen("127.0.0.1", 0)) })
emit answer == "here" or answer == "not here"   # true
```

**[differs.errors]** The kind of an error is the same everywhere. The text behind it is not, nor is the number of the system in it. `omg FILE` and `--vm` show the lines of the source in a traceback; a built program and JavaScript have only the name of the file, the line and the column.

```omg
;;;omg
try { emit [][1] } except e { emit e[0:11] }    # IndexError:
```

**[differs.digits]** `sin`, `cos`, `tan`, `log`, and `pow` and `**` that give a Float can differ in the last digit. `+`, `-`, `*`, `/`, `//`, `%`, `sqrt`, `int`, `float` and the text of a Float cannot.

```omg
;;;omg
emit round(10 ** -5 * 1e9)      # 10000
```

**[differs.bytes]** A String that is made of bytes that are no UTF-8 keeps them, and each of them counts as one character whose `ascii` is the byte. In JavaScript the character U+FFFD takes the place of each.

<!-- omg: not in JavaScript -->
```omg
;;;omg
alloc t := bytes_to_string([97, 255, 98])
emit [length(t), ascii(t[1]), string_bytes(t)]  # [3, 255, [97, 255, 98]]
```

**[differs.depth]** Small procs can call each other 1,000,000 deep on the interpreter, about as deep as machine code and about 800,000 deep through C, and 5,000 deep in JavaScript, where the engine sets the limit. There only a proc that ends with a call of itself [takes no more room](06-procs.md).

```omg
;;;omg
proc count(n) {
    if n == 0 { return "done" }
    return count(n - 1)
}
emit count(1000000)             # done
```

**[differs.paths]** In a program that was built `args[0]`, `module_file` and `executable_path()` are the path of the program. In JavaScript `module_file` is empty, `args[0]` is the script and `executable_path()` the engine, or `false` in a browser.

```omg
;;;omg
emit length(args[0]) > 0        # true
```

**[differs.output]** When the output of a program takes no more, because the disk is full or nobody reads it any longer, `emit` and `print` raise a FileError. In JavaScript the program ends with a message and the exit code 1 instead.

Tested with `tests/kinds.sh`.

**[differs.clocks]** `time_us` counts in steps of a millisecond in JavaScript.

```omg
;;;omg
emit time_us() > 1700000000000000       # true
```

## Raw mode

A [program in raw mode](../12-raw-mode.md) is another language with the same grammar. These rules do not hold for it.
