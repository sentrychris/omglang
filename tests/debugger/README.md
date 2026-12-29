# The debugger's tests

`tests/debugger.sh` builds [`tools/debugger/`](../../tools/debugger/README.md) and the
programs below, and runs them with both engines beside each other: machine code on Linux on
x86-64, the interpreter (`--vm`) on every system. All of it takes about half a minute.

| File | What it asks |
| ---- | ------------ |
| `cases/NAME.txt` | A conversation about `cases/NAME.omg`: what is typed, what the debugger says, what the program writes |
| `cases_test.omg` | Has those conversations again and compares every line. `~ TEXT` under a line is what the interpreter's engine says instead, and `~` alone that it says nothing there |
| `session_test.omg` | A program that runs: stopping it, changing breakpoints two hundred times meanwhile, taking hold of one that runs already, forty that lose their debugger at any moment, faults, a terminal |
| `dap_test.omg` | An editor: a whole session, one in a terminal, mistakes, and sessions in which requests come at random, with things missing. Each request gets one answer |
| `inside_test.omg` | What only the interpreter's engine has to do: programs that read, wait, know of signals, start others; that they do not find the debugger; calling their procs. With files: they have to do the same as without the debugger. The conformance programs do |
| `programs.omg`, `random_test.omg` | Programs at random, see below |

`cases_test`, `session_test`, `dap_test` and `random_test` take `--vm` in front for the interpreter.

To write a conversation, put the lines with `>` into a file beside a program, and have the
rest filled in. Then read it, since it says what the debugger does and not what it should do:

```sh
export PATH=$PWD/bin:$PATH
omg --build tests/debugger/cases_test.omg /tmp/cases_test
omg --build tools/debugger/debug.omg /tmp/omg-debug
omg --build --raw tools/debugger/raw/trace.omg /tmp/omg-trace
mkdir -p /tmp/cases && /tmp/cases_test --write /tmp/omg-debug /tmp/cases tests/debugger/cases/NAME.txt
/tmp/cases_test --vm /tmp/omg-debug /tmp/cases tests/debugger/cases/NAME.txt
```

## Programs at random

`programs.omg` makes a program with procs that call each other and themselves, also as the last
thing that they do and with other numbers of arguments, loops, errors,
`finally`, objects, closures, and generators that others go through to the end or not, and the same program once more with a line before each
statement that writes where it is and what is in its variables. The debugger goes through the
first one with `step` and has to be at the same places with the same values as the second one
says. Then it goes through it again with `next`, `step`, `out`, breakpoints and conditions at
random. Where each of these has to stop is worked out from the first time.

For a longer hunt, from number 500 on:

```sh
mkdir -p /tmp/random && random_test [--vm] /tmp/omg-debug /tmp/random 500 60
```

## Other systems, from Linux

ARM: `omg --build ... --target linux-arm64` for `omg`, `omg-debug` and the tests, and then either
`binfmt_misc` for `qemu-aarch64` with `QEMU_STACK_SIZE=67108864`, or a real one. Windows: `--target windows-x64`, and in Wine

```sh
env -i HOME=$HOME PATH=$PATH WINEDEBUG=-all WINEPATH='Z:\tmp\bin' wine /tmp/bin/dap_test.exe --vm /tmp/bin/omg-debug.exe /tmp/dap 1 30
```

with `omg.exe`, `std/` and `x64/` in `/tmp/bin`, too. The case `others` starts programs of Unix and is left out there. Through C:
`omg --emit-c`, and then `cc -O0`.
