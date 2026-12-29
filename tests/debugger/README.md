# The debugger's tests

`tests/debugger.sh` builds [`tools/debugger/`](../../tools/debugger/README.md) and the
programs below. All of it takes about half a minute. It needs Linux on x86-64.

| File | What it asks |
| ---- | ------------ |
| `cases/NAME.txt` | A conversation about `cases/NAME.omg`: what is typed, what the debugger says, what the program writes |
| `cases_test.omg` | Has those conversations again and compares every line |
| `session_test.omg` | A program that runs: stopping it, changing breakpoints two hundred times meanwhile, taking hold of one that runs already, forty that lose their debugger at any moment, faults, a terminal |
| `dap_test.omg` | An editor: a whole session, one in a terminal, mistakes, and sessions in which requests come at random, with things missing. Each request gets one answer |
| `programs.omg`, `random_test.omg` | Programs at random, see below |

To write a conversation, put the lines with `>` into a file beside a program, and have the
rest filled in. Then read it, since it says what the debugger does and not what it should do:

```sh
export PATH=$PWD/bin:$PATH
omg --build tests/debugger/cases_test.omg /tmp/cases_test
omg --build --raw tools/debugger/raw/trace.omg /tmp/omg-trace
mkdir -p /tmp/cases && /tmp/cases_test --write /tmp/omg-trace /tmp/cases tests/debugger/cases/NAME.txt
```

## Programs at random

`programs.omg` makes a program with procs that call each other and themselves, also as the last
thing that they do and with other numbers of arguments, loops, errors,
`finally`, objects, and closures, and the same program once more with a line before each
statement that writes where it is and what is in its variables. The debugger goes through the
first one with `step` and has to be at the same places with the same values as the second one
says. Then it goes through it again with `next`, `step`, `out`, breakpoints and conditions at
random. Where each of these has to stop is worked out from the first time.

For a longer hunt, from number 500 on:

```sh
mkdir -p /tmp/random && random_test omg-trace /tmp/random 500 60
```
