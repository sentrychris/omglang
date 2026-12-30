# OMG on Windows, macOS and ARM, as it stood on 30 December 2026, 02:35 UTC

Items L67, L31 and L33; ADR 82, 120 and 128.

## Where the work is

Branch on GitHub: `claude/project-thread-6ihrld`. It joins several lines of history: pick commits from it, do not merge it as a whole.

| What | Commits | Base |
| --- | --- | --- |
| `equal-6`: sharp windows, `--icon`, `NAME.app` (ADR 128) | the 7 from 32e43f70b to b783040e5; the files of the branch are those of the last one | 628b2f819 ("stack-8", all that waited for the language), which is in this branch's history |
| Installers and an action for GitHub | f8b1b9940, fbcc6e0fa, b4ce6ce22 (last parent of the head; not in the files of the branch) | 6fd380193, the language's second step |

Machine code for Intel Macs and Windows on ARM, terminals and `--window` on Windows, packages and `system_authorities()` (ADR 120) are below `equal-6` already.
Nothing of this table is in main.

`bin/` on this branch is older than `src/`. Build omg from the new `src/` with the old `bin/x64`, copy `src/runtime` and `std` into `bin/`, build once more.

## What is done

- `window_scale()`, `window_open(title, w, h, {sharp: true})` and the event `["scale", s]`. `std/ui` uses them by itself.
- `omg --build --icon FILE` for Windows: `src/backends/icons.omg` reads the PNG and writes a section with resources. A program without a picture stays as it was, byte for byte.
- `omg --build game.omg Game.app` for macOS: `src/backends/app.omg`, and the signature in `macho.omg`.
- The installers put back what was there when an update is refused. `action.yml` puts omg on the PATH in a workflow.

## What passed

- Sharp windows, before the move to stack-8: 12 suites on Linux (conformance 1,817, standalone 651, macos 486, video 88, builtins 95, regression 73, spec 61, manual 9 and others; docs after a repair).
  `tests/video/scale_test.omg` on real Windows Server 2022, 2025 and Windows 11 on ARM, also when the scale changes while the window is open.
- `--icon` and `.app`, before the move: ui 11, lsp 22, manual 9, docs 3, install 97; driver all but two that failed on that base without these commits too. Pictures are right under Wine. 2,880 damaged pictures gave no other error than ValueError.
- On stack-8: spec 61; driver 270 of 271.
- Signing with `signtool` and `Set-AuthenticodeSignature` on Windows Server 2025, and a scan by Defender, which found nothing.
- Installers: suite `install` on Linux (106) and on real Windows (49). The action on Ubuntu, Ubuntu on ARM and Windows.

## Broken

1. **macOS refuses the signature of an `.app`.** `codesign --verify --strict` says "code has no resources but signature indicates they must be present" (macOS 26, Intel). The program does start from the Finder's `open`, in `/`, and
   `plutil` accepts both files. Probable reason, not tried: `resources()` in `app.omg` writes only `files2` and `rules2`, and macOS wants the older `files` and `rules` beside them. `files` has SHA-1 hashes, so that needs SHA-1.
   Compare with what `codesign -s - --force` writes for the same folder.
2. `tests/driver.sh`, "and the program runs" (Macs only): the test is wrong. The fixture prints its own path, which differs between the two ways.
3. `tests/builtins.sh`, system_authorities(), on the newest Mac on ARM: `sudo security remove-trusted-cert -d` waits for somebody and the suite is ended after 1,500 s. It needs a time limit or another way to take the certificate out.
4. On stack-8, conformance "traceback positions: generator_deep" fails in machine code: two lines of the traceback are missing. These commits do not touch the case or `core.omg`, but stack-8 was not run without them.
5. On stack-8, driver "--doc: a word that is only in what is said" expects the old first line of std/crypto.

## Not tested

- On stack-8 these did not finish or did not start: conformance (977 checks passed when it was cut off, 3 failed, see 4), macos, video, regression, standalone, builtins, lsp, docs, manual, ui, types, install.
- `--icon` on a real Windows: the run was cancelled. `tests/driver.sh` has a check there (what Explorer shows).
- `.app` on a Mac with an Apple processor, and one that a browser has downloaded. Sharp windows on a Mac whose scale is not 1.0: only in the stand-in `tests/macos/machrun.c`.
- Certificates on an Intel Mac. The action and `install.sh` on a Mac.
- The integrator of the language has not answered about ADR 120 and 128. The thread for the rules has read both and agrees.

## Traps

- Windows 11 and Server 2025 enlarge a window with its frame, 2 pixels off what `AdjustWindowRectExForDpi` says; `ow_fit` sets the inside again.
- Wine 9 knows DPI context -3, not -4, and never changes the scale by itself. It has no long paths and cannot replace open files, so `long_paths` and `replaced_files` fail there and pass on Windows.
- A test may change the scale of the screen only where `OMG_TEST_SCREEN=yours`, and certificates go into a store only on GitHub's machines, never on a person's computer.
- A new call of the system for macOS needs its stand-in in `tests/macos/` (`cocoa.h`, `security.h`).
- Windows takes a PNG inside an icon only with four channels of 8 bits.
- GitHub's Macs can keep a job waiting for hours, and their disks are uneven: measure in turns.

## Next step

Repair 1, 2 and 3, look at them on one Mac, then run the suites under "Not tested" once on Linux and `driver` on Windows. The two commits 2860eaeed and 30f0ea808 change `tools/` and `tests/lib.sh`, so they need the full set
of tests (ADR 94); the others can go without them.

For the records: CHANGELOG "Windows are sharp on screens with a high resolution", "`--icon` gives a program for Windows a picture", "An action for GitHub that installs omg"; `.app` only after 1.
What only the owner can do: accounts for publishing at winget, Homebrew, Scoop and the AUR (`docs/agents/releasing.md` says which file goes where), and certificates for signing.
