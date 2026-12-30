# Memory: values in circles are freed without long pauses (ADR 110, part of L52)

As of 2026-12-30, 02:40 UTC.

## Branch and base

- Branch `claude/project-thread-47h38w`, head `2bb03dd74`. The base is `stack-8` = `628b2f819` (the joined language work on
  `language-14`), which is in the history of the branch. It is not on main, and there is no pull request.
- Five commits do the work, `9136f6699` to `8646f387b` (`git log 628b2f819..8646f387b`). After them come `18d5649ce`, a merge that changes
  no file (the branch held an older version, and nothing was force-pushed), `23bf7a3a0`, which writes down the known fault, and `2bb03dd74` (below). For a linear history:
  `git rebase --onto NEWBASE 628b2f819 8646f387b`, then cherry-pick `23bf7a3a0`.
- `2bb03dd74` is `bin/`, built from the source of the branch; `scripts/check-bin.sh` gets the same bytes. After a rebase leave this commit out, run `scripts/build.sh` twice
  and commit `bin/` again by itself.

## What is done

- The search for values that hold each other goes in steps of a few milliseconds, with the program running in between, in machine code
  (`src/runtime/x64/core.omg`) and through C (`src/runtime/omg_rt.h`). The steps only guess. Each set is tested exactly right before it is freed.
- Objects that hold a coroutine which knows them are given back.
- `benchmarks/pauses.omg` measures the longest pause, memory and time. The table is in `docs/adr/0110-the-search-goes-in-small-steps.md`.
  300,000 sessions in circles: longest pause 355 ms before, 7 ms now; through C 858 and 7. Memory 544 MB before, 344 now; through C 983 and 670.
- The price: that program takes 3.8 s instead of 2.5 in machine code. Through C, 10,000 sessions in circles take 1.8 times as long and long chains 3.3 times.
- All these figures were measured on the older base `language-12`. They were not repeated on `stack-8`.

## What passed

- On the older base (`errors-12`), Linux x86-64: cycles, memory, conformance and regression with all five commits. sanitize, raw, ffi, fuzz, spec, kinds, builtins,
  types, docs and manual passed before the two coroutine commits and were not repeated with them.
- On `stack-8`, Linux x86-64: the language suites were stopped before the end. Up to there 1,767 checks passed, among them cycles, memory, regression, builtins and ffi.
- On `stack-8`, with a search step at every (or every 7th) chance and a runtime that checks each value: 9 programs of the corpus with coroutines, 4 random webs
  and 138 random coroutine programs, no difference.
- Real Windows x86-64 on `stack-8`, suites cycles, memory and conformance: 2,116 of 2,120. Windows on ARM: 2,115 of 2,120. The failures are below.

## What is broken

**From this work**
- `tests/process/segments_test.omg` on the interpreter, "held only by what holds itself": fails 8 of 12 times, on the base 0 of 12. To repeat it:
  `bin/omg --vm tests/process/segments_test.omg "$(mktemp -d)" "$PWD/bin/omg" --vm "$PWD/tests/process/segments_test.omg"`.
  The likely reason (not verified): too few search steps in a loop that makes few but large values.
- Perhaps from this work: Windows on ARM, through C, `standing_memory` says "at_once: kept 1056 KB". Seen once; it did not fail on Windows x86-64.

**Also on the base without this work (compared)**
- `generator_deep`: two lines of the traceback are missing.
- `tools/lsp/lsp.omg` does not build (`allocate(name, "")`), so the whole suite `lsp` fails.

**Not compared with the base, but in files that this work does not touch**
- `tests/types/generators.omg`; `--check` over the repository (`std/yaml.omg`, lines 558 and 1079); a text of `--doc` about crypto; names in `std/` (`crypto.hash`, `crypto.hmac`, `io`, `text`).
- On both Windows systems: JavaScript in "no memory left" ends with exit code 134.
- The fuzzer's generator can write a default value that uses a later parameter, which is an error by the rules:
  `fuzz programs --seed 9304 --count 1 --with operators,generators,keys,names`.

## Not tested

- On `stack-8`: sanitize, the suite fuzz, and on Linux conformance, spec, docs, gdb, parity, rebuild and what else comes after `debugger` in `tests/run.sh --list language`.
- Linux on ARM: passed on the older base without the coroutine commits; the run on `stack-8` was cut off by GitHub without a result.
- Macs: no result.

## Traps

- Every place that holds a value needs a count of its own whenever a list, dict, closure or cell is made, or a step there frees what is in use.
- What a new kind of value holds goes into `rt_sides_of` (`core.omg`) and `omg_node_holds` (`omg_rt.h`) in the same commit.
- Free nodes are linked both ways: `[16]` = -1, `[8]` the one before, `[0]` the next. Code that frees or takes nodes by hand has to keep that.
- To find mistakes: copy `bin/omg`, `bin/x64` and `bin/std` to a folder, put `core.omg` through `tests/memory/often.awk` (`-v every=1`), then run `tests/memory/apply.sh DIR/x64`.
  Programs that this `omg` builds check their memory. For C: `-DOMG_SEARCH_EVERY=1` with `-fsanitize=address,undefined`.
- Times differ by up to a third from run to run; pauses and memory do not.

## Next step

1. Repair `segments_test` on the interpreter: let `rt_step_owed()` count the bytes of large blocks too, then measure the pauses again. Look at the C runtime for the same.
2. Run the suites under "Not tested", then join the commits and rebuild `bin/`.
3. Later: memory of one size is never used for values of another size; letting go of one very large structure still frees all of it at once.
