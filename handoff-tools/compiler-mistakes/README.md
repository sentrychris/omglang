# Tools for finding mistakes in OMG

Written on 2026-12-29 by the thread "Find mistakes in the OMG compiler". They have paths
of that container in them (/home/user/omglang, /tmp/w, /tmp/tc3): change those first.
The fuzzer of the repository, tests/fuzz, is the first thing to run; these go beyond it.

| File | What it does |
| --- | --- |
| wt.sh | builds src/ of the repository in a clone and makes /tmp/tc3 (and /tmp/checked3, with checked memory) links to it, so that runs with an older build go on |
| ways.sh FILE [vm x64 mem c clang js arm] | runs a program every way and shows what differs from the VM (TC: the toolchain, SHOW=1: the output) |
| suites.sh LOG SUITE... | the repository's suites in a second work tree |
| fz.sh SEED SECONDS WAYS | the fuzzer with the newest toolchain (BIN: a built fuzzer) |
| mut.py SEED SECONDS WAYS | changes real programs of the repository a little and compares the ways; `san` is C with sanitizers. WRAP=1: the program is a proc that is called in a `try` three times, for what errors free |
| red.py FILE WAY | makes a program that differs smaller |
| matrix.py, bmatrix.py | every operator, and every builtin, with every kind of value |
| dmg.py | damaged .omgb files |
| lk.sh FILE... | memory that is never freed, through C with LeakSanitizer |
| dbg.sh | the conformance corpus built with --debug |
| wk1.omg, sh1.omg | workers and shared memory under load |
| doc/ | what language.md says, as programs |
| std/ | the standard library against Python |
| raw/wide.py SEED PROCS | a raw-mode program over all 64 bits on stdout, and what it has to print on stderr, from its own evaluator |
| raw/wide.sh FROM TO [arm] [c] | runs those on x64, ARM and through C |
| raw/camp.sh FROM TO [arm] [c] | tests/raw/check/random.omg with many seeds |
| raw/wide2.sh | the same as wide.sh, several seeds at once |
| big2.sh WAY FILE... | big test programs of the repository against machine code: c, arm, vm, mem (checked memory), each with a HOME of its own |
| prf.sh | the conformance corpus with --profile and from .omgb |
| rp.sh | the conformance corpus typed into the REPL |
| clang.sh O2 | the conformance corpus through C with clang (leaves files in tests/conformance/tests) |
| cmpb.sh OLD NEW FILE | do two toolchains make the same machine code? |
| fmtcmp.sh FILE | is a file still the same program after `omg --fmt`? Needs a formatted copy of the tree in /tmp/w/fmtree |
| doc/f1 f2 f3 n1 p1, go.sh FILE WAYS, go2.sh | files, network and processes as language.md has them, each way in its own folder |
| big3.sh | big2.sh with TC and CK for the toolchain |
| armomg | takes the place of `omg` (OMG_NATIVE=...) in a suite: every program that a test builds or runs is built for ARM (ARMTC: the toolchain) and runs in qemu-aarch64. What looks for x64/ beside OMG_NATIVE fails (one check of `cycles`) |
| long/gen.py SEED | a program that runs for as many steps as it is told, with values that live long and errors that are caught |
| long/run.py FROM TO WAYS [STEPS] [JOBS] | runs those every way (vm x64 mem js c san arm), says what differs and which way took much memory |
| errors/g2.py c | 174 statements that fail, each 60,000 times: how much stays in memory (gcc -shared -fPIC mi.c -o mi.so first) |
| errors/bi.py | every builtin with wrong arguments through C: does it grow (mi2.c)? |
| errors/deep.py | errors with 2 to 70 values waiting on the stack |
| random/run.sh GEN FROM TO REF WAYS... | programs of a generator beside it, each way against REF. Ways: vm x64 mem js c arm steps dbg many old (TC, CK: the toolchains) |
| random/trees.py grow.py dicts.py | generators: trees and lists that change while they are used, lists and texts that grow, dicts |
| random/wide.py | procs with up to 600 variables, up to 6,000 globals |
| random/leaks-grow.py, random/scale.py | does the memory of a changed real program grow with its calls (through C); does the time of the compiler grow with the square |
| many/group.py, many/go.sh FROM TO [c, linux-arm64] | files that import each other, each program alone and out of `omg --build --many` |
| many/trace.py, many/tr.sh FROM TO | errors at every place of programs with lines far apart: the traceback of machine code and of the VM |
| js/ | the browser's JavaScript. The generators themselves are in the repository: tests/browser/node/run.sh. Here: mp.py, m2.js, m4.js (Math against exact values, needs mpmath), as.js, as2.js, asd.py (turns of promises), px.js, px2.js (every trap of a proxy), ord.js (order in patterns), miss.js (which built-in members are missing), case.sh FILE N ENGINE (one case of a script of programs.js), one.sh (an OMG program through --emit-js in the engine) |
| random/lent.py SEED | expressions that look at values in the middle of others, containers made for the occasion, builtins that take away what is looked at, many letters that wait for each other |
| ways3.sh FILE | one program every way against the VM (TC, CK) |
| lo.py | `unshare -n python3 lo.py tests/run.sh browser`: a network of its own, so that two runs of the browser suite do not meet on the same ports |
| js/ob.sh, js/ths.py, js/dd.sh, js/suite.sh, js/mk.sh | which case of a script of objects.js or things.js differs, sorted by kind; one file beside Node; all of tests/browser/js |
| ways/hh.sh FILE TOOLCHAINDIR | one program on the VM against machine code, JavaScript and C |
| ways/two.omg TARGET FILE... | is TARGET compiled the same after each of the others in one process? |
| ways/never-runs.py OMG | 113 lines behind `if true` and `if false`: does the compiler say the same of their names? |
| ways/trut.py SEED TOOLCHAIN | conditions with values of every kind |
| ways/gen_drop.py, ways/drop.sh | coroutines that are let go, failed or gone on with inside 29 kinds of operators |
| ways/red.py | takes the cases out of such a program that the difference does not need |
| generators/lazy.omg, generators/cmpall.sh, generators/inplace.omg | every loop of a program over a generator instead: the corpus, and the compiler itself |
| fmt/f.py SEED, fmt/sp.py SEED | one program of the repository with other spaces, empty lines, comments and line breaks (sp.py: also inside brackets): is it the same program after `omg --fmt`, with every comment, and does a second run leave it alone? The toolchain's path is at the top |
| node-names/kt.py OMG [REPO] | names and keys called like the nodes of the syntax tree (`block`, `try`, `func`, ...) in 25 places each: every way to run, --check and --fmt against the same program with the name zzz (30 s). Found the crash with `{block: proc() { import ... }}` |
| operators/ops.py TOOLCHAIN CHECKED DIR [c] | every operator with each pair of 26 values, as constants, variables, known kinds, in `+=`, lists, fields, loops: 140,000 expressions, the ways against each other (40 s) |
| operators/genc.py, operators/chk.py TOOLCHAIN DIR | the same without `try`: does --check complain about one that runs well? |
| operators/nk.py TOOLCHAIN CHECKED | none and other values as keys and arguments, 43 statements with 14 values and 11 containers |
| named/named.sh SEED TOOLCHAIN CHECKED [c] | programs of 40 calls with names (procs, methods, classes, closures, super, other files, up to 40 parameters), and what they have to print by a model in Python (named.py) |
| named/chk.sh, named/static.py SEED TOOLCHAIN | does --check leave the good calls alone, and find each wrong one of what the compiler knows? |
| named/many.sh, named/arm.sh SEED TOOLCHAIN | the same programs through --build --many, line by line in the interactive mode, and for ARM in qemu |
| match/gen.py SEED, match/run.sh SEED TOOLCHAIN CHECKED [c], match/many.sh FROM TO | `match` whose cases have tests (`case x if ...`), each beside the same as `if` and `elif`: the two against each other, every way to run, and before and after `omg --fmt`. Paths: /tmp/w/cs |
| match/chk.py | does `--check` say the same of both forms? |

These files are here for whoever goes on with the work, not for main: they have the paths of a
container that is gone, and no suite runs them. What was worth keeping for good is in tests/fuzz.
