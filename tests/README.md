# OMG test suite

End-to-end tests for the toolchain: the `omg` command, the REPL, the
back ends, and the checks that hold the different ways of running a
program to the same answers.

## Running

```sh
# Run everything (bin/omg is checked in; nothing to build first)
tests/run.sh

# Or just one suite
tests/run.sh builtins
tests/run.sh repl regression

# Those for the language, std/ and the toolchain, or those for the programs written in it
tests/run.sh language
tests/run.sh programs

# One thing at a time, when a test only fails in company
OMG_TEST_JOBS=1 tests/run.sh

# The toolchain on its own: no compiler of any kind needed
tests/standalone.sh
```

Exit code is `0` on full success, `1` if anything failed, `2` if there
is no `omg` that runs here.

Suites run beside each other, as many as there are processors, and each
prints its part when it is done. `conformance`, `parity`, `bench` and
`rebuild` run after the others. On four processors a full run takes
about ten minutes, half of it for OMG OS in QEMU, which is left out where
QEMU is not installed.

Use a Git checkout. Some checks run Git commands in the project itself.
In a container, use an init process (for example, Docker's `--init`) so that
children left by a command that times out are reaped. Tests of signals and
of the music player check that the processes have gone away.
If using a wrapper, check the signal dispositions it passes to the
tests. A Python wrapper that called `exec` with SIGXFSZ still ignored
changed the list of ignored signals in the Linux reference for `usignals`.
For the kernel comparisons use a Linux host that allows the system calls
being compared. A container can deny a call before Linux checks its arguments.

A suite that takes longer than 25 minutes (`OMG_TEST_LIMIT`, in seconds), or
in which no check got done for 15 (`OMG_TEST_STILL`), is ended and counts as
failed, with what it had printed and what it was doing. When several run, the
log says every five minutes which ones are at work. In a suite, `within SECONDS COMMAND...` does the same for one
command: use it for programs that wait for others.

What a suite writes is deleted at the end. With `OMG_TEST_LOGS=DIR` the logs
of those that fail are copied to `DIR` first, for OMG OS what each machine said
on its serial line. CI keeps them for two weeks: `os-boot-1-logs-1` and the like on the page of
the run (the first number is the machine's, the last says which try). If the ordinary update reports a filesystem warning or fails a disk
check, `os-boot/` also holds the [two test disks](../docs/handoff/disks-and-devices.md#a-damaged-tree-at-startup)
`update-before.img.gz` and `update-after.img.gz`. CI puts `update-good.log`
beside them. When running just one suite, look for the log under `alone/`.

### On several machines

CI shares the suites among machines, so that a run takes less time
([ADR 57](../docs/adr/0057-files-are-tested-once.md)):

```sh
tests/run.sh --part 1/3          # what the first of three machines does
tests/run.sh --list --part 2/3   # only the names
OS_BOOT_PART=1/2 tests/run.sh os-boot    # the same for the parts of os-boot
```

[`seconds.txt`](seconds.txt) says about how long each suite takes; the longest are given out first,
each to whoever has the least to do. A new suite needs no line there, only one that takes minutes
does. Each run shows at its end how long the longest took, and `OMG_TEST_TIMES=FILE` keeps
all of them. A check that took 20 seconds says so, and with `OMG_TEST_LONG=2` one that took two.
How many machines there are for each system stands in `scripts/ci-systems.sh`, which also decides what a pull request
is tested with ([ADR 94](../docs/adr/0094-the-language-is-tested-first.md)).

The suites that put hundreds of programs through the C compiler (conformance, builtins, ffi, regression) do so with
`-O0` and without the procs of the runtime that nobody calls (`quick.h`), which takes a fraction of the time. `OMG_TEST_C=full` gives them the `-O3` that people get. CI does that on Linux
with x86-64 and on macOS; all other suites use `-O3` everywhere.

### Tests of OMG OS on a crowded computer

The runners of CI are shared, and a machine in QEMU can stand still there for
half a second, or get a tenth of the time it is used to. A check that is only
right on a computer with nothing else to do fails there once in a while, which
costs everybody time. So:

- Wait for the thing itself: a line on the serial line, a counter, the end of a
  program. A limit is for a broken kernel, and can be long.
- "Not later than" is the best of several tries. "Not earlier than" always holds.
- A part of `os-boot` writes only files that no other part has, and leaves alone what is made
  before the parts begin. They run side by side, the longest first, so nobody knows which comes
  before which.
- Try new checks with a QEMU that stands still again and again, and next to
  programs that keep all processors busy:

```sh
QEMU=tests/os/qemu-stops.sh tests/run.sh os-boot os-net   # OMG_OS_STOPS=700: the longest, in ms
QEMU=tests/os/qemu-slow.sh RUN=10 STILL=90 tests/run.sh os-boot   # a tenth of the speed all the time
```

`OS_BOOT="calls clock" tests/run.sh os-boot` runs only those parts of it. More tools for the kernel
in `tests/os`, each with its use at the top: `beside-linux.sh` (what a program prints on a Linux
kernel and on OMG OS, both in QEMU), `slow-flush.c` (a disk that takes long to write everything
out), `instructions.c` (how many instructions of which procs one request takes).

After changing anything under `src/`, run `scripts/build.sh` first:
the tests exercise `bin/omg`.

Nothing has to be installed. Two optional tools widen the coverage,
and their checks are skipped without them: `node` (everything about
`--emit-js`) and a C compiler (everything about `--target c`).

The scripts are bash. On Windows run them from Git Bash; they then
test `bin/omg.exe`. `OMG_NATIVE` can be set to test a binary that
lives somewhere else.

### What only GitHub's machines show

A suite that passes here can fail there for one of these reasons. Each of them
has stopped a pull request at least once.

- **They stand still for a moment, and some are half as fast.** Count how long
  nothing has happened, not how long it takes, and wait for what comes last. To
  see it here, let twelve busy loops run beside the test.
- **A window's title is there before what is in it.** A script for a window waits
  for something that is drawn after the first time, before it clicks or types.
- **The user is not root**, so files without the right to be read stay closed
  (`setpriv --reuid=65534 --regid=65534 --clear-groups` tries it), **and SIGPIPE is
  ignored**, so `yes | head` complains. `tests/run.sh` takes that back; a suite that is
  started without it has it still.
- **Other fonts**, on ARM only DejaVu. What measures or draws text sets
  `OMG_FONTS=tools/draw/fonts`.
- **Other versions of the usual tools.** Ubuntu 26.04 has `mkdir` and others written
  in Rust, whose `mkdir` two programs can both succeed in, and a bash that calls
  itself by another name in its errors. They say "Permission denied" where GNU's say
  "Operation not permitted", "Invalid input" for "Invalid argument", and their `cat` says
  nothing when a connection is cut off. Compare whether something failed, not the words.
- **Ports from 32768 on** are given to connections of any program, and nobody can
  listen there for a minute afterwards. Tests take numbers from 10000 to 32767.
- **The folder of a test has a name made at random.** A pattern as short as `x` finds
  itself in it one time in ten.
- **QEMU's keyboard holds five keys.** A test presses five in a second.
- **Windows**: a variable `TZ` with a slash is changed by Git's bash on its way to a
  program, `RUNNER~1` stands in paths, a missing folder is error 3 and not 2, and a
  program that has just ended cannot be ended. There is no `/tmp` and no `/etc/passwd`, and
  `file_info(...).mode` has no permissions for others. With Wine much of it can be seen here:
  `omg --build X.omg X.exe --target windows-x64`, then
  `env -i HOME=$HOME PATH=/usr/bin:/bin WINEDEBUG=-all wine X.exe`.
- **macOS** has the bash of 2007: no `wait -n`, no `mapfile`, no `${x,,}`. Its `seq -s ' '` ends with a
  space, and its `sed` knows no `\|`. All programs together have 4 MB of the memory that
  `shared_make` gives, and one program eight pieces of it.

## Who is the referee?

There is no second implementation to compare against. Four things
take its place:

- **Stated answers.** Every program in `tests/conformance/` comes with
  the output it must print, and is run as `omg` runs it, interpreted
  (`omg --vm`), built to machine code, built through C, and as
  JavaScript.
- **The back ends against each other.** For the examples, the tools
  and many individual checks, what a built program prints must equal
  what the interpreter prints.
- **A small reference interpreter**, `tests/fuzz/reference.omg`, which
  shares only the parser with the compiler. It covers part of the
  language, and says what random programs must print.
- **Fixed points.** The compiler, compiled and interpreted, must emit
  the same bytecode for its own source; and `omg` rebuilding itself
  twice must give the same file.

## Layout

| File                   | What it tests                                        |
| ---------------------- | ---------------------------------------------------- |
| `tests/run.sh`         | Top-level runner: which suites there are, and which can run beside each other |
| `tests/lib.sh`         | Shared assertions (`assert_eq`, `assert_stdout`, …), and `side_by_side` |
| `tests/builtins.sh`    | Process & I/O builtins: `subprocess`, `exit`, `getpid`, `stdin_readline`, `stdin_read`, file seeking, `file_info`, `remove_dir`, `std/files`, the program's own streams by name, `print`; interpreted and built |
| `tests/driver.sh`      | Every `omg` mode: run `.omg` / run `.omgb` / `--compile` / `--build` and its `--target`s / `--emit-c` / `--emit-js` / `--disasm` / `--help` |
| `tests/repl.sh`        | REPL behaviour: state persistence, multi-line input, error recovery, exit/quit/EOF, closures |
| `tests/syntax.sh`      | Malformed programs: a one-line `SyntaxError`, exit code 1, the same message from run, `--compile` and `--build`, and nothing written. The place of each instruction in the bytecode (`tests/places/cases.omg`) |
| `tests/regression.sh`  | Specific bugs we've fixed: control-flow inside `try`, float-bits decoding in `compile_source`, `args[0]` semantics, doubled `RuntimeError:` prefix, `;;;omg` header is optional, line numbers in a file with no header, stdout/stderr ordering, objects freed when the last reference goes |
| `tests/cycles.sh`      | Values that hold each other are freed, and nothing else is: the language's tests and webs of values that change at random, with a runtime that searches at every 7th chance and stops when a count is too small |
| `tests/memory.sh`      | The runtime of machine code looks after its memory: a runtime that notes what it hands out and gets back (`tests/memory/checked.omg`) finds mistakes that are put into it on purpose, and none while the language's tests run and the compiler compiles itself |
| `tests/conformance.sh` | The conformance corpus every way: interpreter, machine code, through C, JavaScript; each program once more in a coroutine that stands still at every proc and block (`OMG_TEST_EVERY=1`: also all of them through C, not a fourth); some ninety errors, each at the line and column that is marked in `tests/places/errors.omg`, with the same traceback every way; 22 ways to use up the memory (`tests/places/memory.omg`), of which the traceback has to name the line; plus stack-limit checks that only make sense for an executable, and the errors only the machine-code runtime raises (a result that does not fit in 64 bits, a list or nothing in arithmetic, a Bool in an ordering) |
| `tests/conformance/`   | The corpus itself: `NAME.omg` must print `NAME.expected`; `fail/NAME.omg` must die with the error kind on its `# expect:` line, and with the frames in `NAME.traceback` if there is one |
| `tests/spec.sh`        | The rules of the language (`docs/spec`): each has a name and an example, the examples do what the pages say in every way to run a program, and the grammar fits the parser, for the programs of this repository, for some made from it by chance, and for some with mistakes. `tests/spec/README.md` |
| `tests/long.sh`        | A server with clients that behave badly is as large in the second half of its time as in the first, and answers as fast; a program that has no files, no disk or no memory left gets an error for it and goes on. 20 seconds each; `OMG_LONG_SECONDS=86400` for a day. Linux, and the limits on macOS too |
| `tests/run_many.omg`   | Runs a list of programs, several at a time, and keeps what each said. A shell that starts hundreds of small ones takes ten times as long on Windows |
| `tests/quick.h`        | Lets gcc leave out what nobody calls also with `-O0`: `$QUICK_C_FLAGS` of `lib.sh` has it |
| `tests/kept.sh`        | The conformance programs of released versions, as they were, with the toolchain of today; `tests/kept/X.Y.Z.txt` lists those that do something else on purpose. And whether every option, builtin and public name of `std/` is there as in the last version |
| `tests/fmt.sh`         | The formatter, `src/format.omg`: what it makes of what (`tests/fmt/cases.txt`, a case for each thing that is written in one way), and programs with other spaces and empty lines in them, which have to come out the same. `OMG_TEST_EVERY=1`: all programs of the repository |
| `tests/fuzz.sh`        | Damaged copies of real programs through the compiler, the back ends and the formatter; random programs every way against an interpreter written for the purpose. Fixed seeds, so the same every time. `tests/fuzz/README.md` says how to search further |
| `tests/http.sh`        | The web server as `tools/lib/http.omg` hands it on, asked by curl and by a scripted client |
| `tests/server.sh`      | `std/http`: requests in odd shapes byte for byte, files and paths, packed answers, two engines that stand in for TLS, many connections, stopping; the same odd requests beside Go's `net/http`; 100,000 damaged ones; curl, Python and Node as clients. Ports 23000 to 23009 |
| `tests/tools.sh`       | The programs in `tools/`: their own test suite interpreted and built, and the HTTP server answering real requests both ways |
| `tests/db.sh`          | `omgdb`: SQL results and the on-disk format, with files written by the interpreted database read by the built one and back |
| `tests/h265.sh`        | The decoder for H.265 against the sums of libde265, for films made at random, and that for HEIC photos; both with damaged files too, on every back end; and the two programs that the film player and the picture viewer start for them |
| `tests/heaac.sh`       | The decoder for the high tones of HE-AAC by the sums of small files made at random, with damaged ones too, on every back end; that nothing OMG comes with has it; and the program that the music player and the film player start for it, with and without it |
| `tests/video.sh`       | The video tools: the H.264 decoder against checksums from ffmpeg, for clips in the Baseline, Main and High profile, with settings picked at random and with pictures made of two fields; the MPEG-2 decoder against ffmpeg, for films made at random and damaged ones; recordings of television and camcorders, whole and with lost pieces; the VP8 and VP9 decoders against those of libvpx, for films made at random, and with damaged ones; the AV1 decoder against those of dav1d, for small films of three encoders and damaged ones; the AAC decoder against its checksums on every back end; the `window_` builtins and the player on a display (Xvfb on Linux, when installed); the `audio_` builtins and the player's sound against a sound server that plays into nothing (on Linux PulseAudio when installed, else `tools/desktop/sound`) |
| `tests/names.sh`       | Finding computers by their names, `tools/names`: a made-up network with name servers that are slow, silent, wrong or lying, and computers that want the same name or answer for others; then the program itself with a name server of its own on this computer, asked by OMG's own `dns_lookup`, over UDP and TCP. Linux only |
| `tests/sound.sh`       | The sound server (`tools/desktop/sound`): its mixer on every back end (sums, volumes, how clean other rates come out, packets cut short); then the server itself with programs that play through the `audio_` builtins: two at once with every sample found again in the sum, one killed half way, one server playing through another, bad manners and 3,000 damaged conversations beside a program that must lose nothing, volumes, sound cards that come and go, and PulseAudio's `pactl` when installed. The server needs Linux on x86-64 |
| `tests/usb.sh`         | Files of cameras and phones on USB (`tools/usb`): every question to 16 kinds of devices that do not exist and are odd in the ways of real ones, then three programs at once that do things at random while transfers fail or the device is pulled out; and that pictures of webcams, which come in parts that can get lost, arrive whole or not at all. Needs Linux on x86-64. `tests/usb/README.md` says more |
| `tests/wifi.sh`        | Wireless networks (`tools/wifi`): the ciphers against the numbers in the standards, some twenty situations among access points that are programs, with a clock of their own (an hour takes a second), a thousand networks made up at random, and the service with its command. The same situations again with the driver for Intel's cards and a card that a program imitates (`tests/fixtures/wifi/intel_chip.omg`), and what goes wrong with such a card. Both once more with the station as a program without rights, thousands of conversations in which that program says something wrong, and whether it really has nothing open but its pipes. The adapter on USB is in `tests/os-net.sh`; how to try the card in a virtual computer is in `tools/wifi/README.md` |
| `tests/print.sh`       | Printing, `tools/print`: `lp`, `lpstat`, `cancel` and `printers` with printers that are made up (`tests/print/printer.omg`), which run out of paper, hang up in the middle, are busy, jam, forget, or are switched off; the same on USB, with a service between and a cable that is odd in many ways (`tests/print/usb_test.omg`, `tests/fixtures/os/usb_printer.omg`), and the service by itself (`tests/print/cable_test.omg`); both windows with keys and mouse but no screen (`tests/print/dialog_test.omg`); the parts by themselves, 3000 damaged answers among them; PDF files that are drawn for printers that take none; the pages read by a program that has nothing in common with the one that writes them, and PDF by poppler where it is installed. Never tried with a real printer. Linux only |
| `tests/mail.sh`        | Mail, `tools/mail`: mails that Python's `email` writes are read and the other way round; IMAP and SMTP with a server that is made up (`tests/mail/server.py`), with all that a server can know and with none of it, and with nine that break, lie or answer nothing; the postman; somebody at the window, with the real browser for designed mails (`tests/mail/window.omg`); mails of other programs, and the command `mail`. Needs Python and `openssl` |
| `tests/calendar.sh`    | Calendars and address books, `tools/calendar`, `tools/apps/calendar`, `tools/apps/contacts`: the formats, repetitions and time zones; two computers and a server that is made up (`tests/calendar/server.py`), with all that a server can know and with less, and with moods in which it breaks, lies or sends far too much; invitations; reminders and the program in the background; both windows, and somebody who does anything in them. `tests/calendar/compare.py` compares with two libraries of Python, by hand |
| `tests/keys.sh`        | Passwords that programs keep, `tools/keys`: the file, damaged ones, the service, another password |
| `tests/camera.sh`      | Webcams on USB (`tools/camera`): 24 cameras that do not exist, among them old and new ones, a second one for infrared, ones that leave out the end of a picture, stop in the middle, find no room on the bus or are pulled out; damaged descriptors, and the colours of each format; then the command `camera`, and the window with keys and mouse but no screen, also with somebody who presses anything. Needs Linux on x86-64. Never tried with a real camera; `tests/camera/README.md` says more |
| `tests/scan.sh`        | Scanning, `tools/scan`: `scan` and `scanners` with scanners that are made up (`tests/scan/scanner.omg`), which have no paper or paper that is stuck, are busy or asleep, hang up in the middle, describe themselves in odd ways, or never answer; finding them on the network, and on USB behind the service for printers; the window with keys and mouse but no screen (`tests/scan/dialog_test.omg`); the parts by themselves, 700 damaged answers and pictures among them; the files read by poppler, and the made-up scanner used by SANE, where they are installed. Never tried with a real scanner. Linux only |
| `tests/ocr.sh`          | Reading scans, `tools/ocr`: pages in 20 languages that the tests make themselves (`tests/ocr/page.omg`), turned, tilted, blurred, light on dark, in two columns; where the words are, words behind the pictures in a PDF and what poppler and qpdf say to that; damaged networks and pictures of nothing; reading in a process of its own; the command `ocr`. How it does with real scans is in `tools/ocr/README.md` |
| `tests/shell.sh`       | The command shell (`tools/shell`) against the system's own: 296 scripts written by hand, 25 pipelines of the programs in `tools/unix/` and 500 scripts made up from a seed must print the same and end with the same status; then line editing, history and completion on a terminal (`tests/shell/typing.omg`). Needs Linux on x86-64; elsewhere it only runs one script, interpreted |
| `tests/browser.sh`     | The web browser's parts, with no network and no screen: hashes, ciphers and public-key sums against 116 reference vectors and 6,320 of Project Wycheproof; certificate chains against a small authority made for the tests, and 91 cases of revoked certificates; who owns a name, cookies, and what the pages of one site get from another, as in Chromium; a program in the place of a page's process that lies to the browser; addresses, the HTML parser and gunzip against files of wanted answers; the PNG, GIF and JPEG decoders by checksum; the place of every box of a page; a page painted to the same pixels everywhere; the HTTP client against a server in OMG; and TLS handshakes against `openssl s_server`, with and without revoked certificates (skipped without openssl and on Windows). `tests/browser/README.md` says where each fixture came from. |
| `tests/curves.sh`      | The curves P-256, P-384 and P-521 and RSA in `std/crypto` ([`tests/curves`](curves/README.md)): secrets and points at the ends of what they can be, keys, secrets and signatures there and back with `openssl`, the same answers from every back end, and, where there is `valgrind`, as many machine instructions for every secret |
| `tests/trust.sh`       | Certificates and keys in `std/tls` ([`tests/trust`](trust/README.md)): files and texts as people have them, on every back end; 187 chains out of 6,000 made by chance, with the verdicts of Go; certificates, answers about them and keys with damage at every byte; keys in every form that `openssl` writes, which signs and checks at the other end |
| `tests/tls.sh`         | TLS in the library, `std/tls` ([`tests/tls`](tls/README.md)): two engines in memory with all versions, ciphers, groups and keys, byte by byte and in any pieces; 1,500 handshakes in which something is damaged or one side lies; connections with time limits and lines that are cut; and ours against those of OpenSSL, Go, Node, Python and curl, each where it is there |
| `tests/apps.sh`        | OMG-DOOM, OMG-Craft, OMG-GPT and Pulse: builds each one's own test program (`tools/<app>/*_test.omg`) and runs it, and drives `omgdoom` from the command line, with one frame that must be the same on the VM and built. OMG-Craft's OpenGL render and OMG-GPT's window are checked on Windows only |
| `tests/draw.sh`        | The drawing library, `tools/draw`: kerning against HarfBuzz, letters against FreeType, shapes, pointers, pictures, fonts of web pages, damaged fonts, SVG drawings beside those of Chromium, and one picture with the same pixels built, on the VM and as JavaScript. `tests/draw/README.md` says where the answers came from |
| `tests/pdf.sh`         | Reading PDF documents, `tools/pdf`: pages beside Poppler's, text, links, locks, forms, broken and damaged documents. `tests/pdf/README.md` |
| `tests/documents.sh`   | The window for PDF documents, `tools/apps/documents`: pages, chapters, finding, copying, forms that are filled in and saved, printing, a reader process that dies, a user who does things at random, and its window on a display. `tests/documents/README.md` |
| `tests/writer.sh`      | The word processor, `tools/apps/writer`: changing documents and taking it back, tables, lists, `.docx` and `.odt` written and read again, every word of four documents beside where LibreOffice has it, what is lost is named, damaged files, suggested changes and comments, every entry of every menu, people who press anything, drafts after a crash, and its window on a display. `tests/writer/README.md` |
| `tests/sheet.sh`       | The spreadsheet, `tools/sheet` and `tools/apps/sheets`: 1,010 formulas with the answers of LibreOffice and 420 with those of mpmath, what people do with a book and taking it back, `.xlsx`, `.ods` and `.csv` written and read again, damaged files, what is lost is named, every entry of every menu, people who press anything, drafts, pages as PDF, and its window on a display. `tests/sheet/README.md` |
| `tests/audio.sh`       | The readers of music, `tools/audio`: 88 small MP3, FLAC, Vorbis, Opus, M4A, AAC, WAV and AIFF files by the sum of their numbers, jumping about in them, titles and covers, broken files; a few of them on the VM and as JavaScript. `tests/audio/README.md` says with what the readers were compared |
| `tests/ui.sh`          | The toolkit, `tools/ui`: every widget with the mouse and the keys, layout, text and its undo, menus, dialogs, a user who does things at random, the pages of the gallery as pictures, and the programs in its guide. `tests/ui/README.md` |
| `tests/edit.sh`        | The text editor, `tools/apps/edit`: files that keep their bytes, colours, line commands, finding, texts that come back after a crash, programs it runs and checks, a user who does things at random, and its window on a display. `tests/edit/README.md` |
| `tests/lsp.sh`         | The language server, `tools/lsp`, as an editor sees it: everything that it can do on small projects, the protocol with its mistakes, syntax errors and refused programs compared with the compiler on thousands of files that somebody has broken, random typing compared with a server that has never seen the text, messages that make no sense, the memory after thousands of keystrokes, what is said about every builtin with its example run, and no false alarm in any program of the repository. `tests/lsp/README.md`, also about trying it in a real Neovim and VS Code |
| `tests/debugger.sh`    | The debugger, `tools/debugger`: written-down conversations with it, a program that is stopped and changed while it runs, an editor (DAP) that also asks at random, a window, and programs made at random that say themselves where they are and what is in their variables. See `tests/debugger/README.md`. Linux on x86-64 |
| `tests/code.sh`        | The code editor, `tools/apps/code`, with the real language server, debugger and git behind it: problems, suggestions, renaming, breakpoints and steps, commits, searching in all files, a user who does things at random, and its window. See `tests/code/README.md`. Linux on x86-64 |
| `tests/term.sh`        | The terminal, `tools/apps/term`: what it shows compared with tmux, answers, keys, mouse and pasted text, another width, selecting, searching, tabs, pictures, a shell and `tools/nano.omg` running in it, a program and a user who do things at random, and its window on a display. `tests/term/README.md` |
| `tests/settings.sh`    | The settings window, `tools/apps/settings`, without a screen: every page with the mouse and the keys, the file that comes out, all time zones of the built-in table, the network with files made up for it, what is said about the computer, and a user who does anything |
| `tests/software.sh`    | The window for installing programs, `tools/apps/software`, without a screen: adding a source, installing, opening, updating and removing with the mouse and the keys, a list that somebody changed, a program that is in the way, and an installation that is stopped |
| `tests/desktop.sh`     | The window server of the OMG desktop, with no screen: a scripted user with two programs, every answer the server gives to a program that speaks the protocol itself, a program that stops answering, 9,000 random requests, every character of all keyboards and what dead keys make, a made-up screen with a mouse and a keyboard, and the server in a window of another one. Linux only |
| `tests/unix.sh`        | The commands of OMG OS (`tools/unix`): about 2,100 calls in the scripts of `tests/unix/` must print what the GNU commands printed for them. `tests/unix/compare.py` makes up more calls and compares both. Linux only, and `ping` only where the system lets programs send its messages |
| `tests/ssh.sh`         | SSH (`tools/ssh`): the curves with the numbers of their RFCs, key files of OpenSSH, two ends of a connection and somebody in between who changes, repeats and takes away messages; then `ssh`, `scp` and `sftp` against our `sshd` with a terminal, forwarded ports and keys that may do little; silent callers and 170 who say broken or odd things; and OpenSSH on either end, where it is installed. Linux only |
| `tests/desktop-shell.sh` | The shell of the desktop on that server, with scripted users who try the launcher, bar and menus, messages, settings that change, opening a crash report in Logs, logging out, a program that does not answer, a disk that fills up and a battery that runs down, pictures of the screen, wireless networks, one without a mouse, and the desktop in German and in Arabic. They read what a screen reader would. Also installed programs, settings and zones of time without a screen. Linux only |
| `tests/reader.sh`      | The screen reader, `tools/desktop/reader`, on the window server of the desktop: scripted users with nothing but keys, and every line that they would hear, in the toolkit's controls, the shell, the terminal, the browser, the editor, the file manager and the settings; and that no other program finds out what is said. `tests/reader/README.md`. Linux x86-64 only |
| `tests/typing.sh`      | Input methods, `tools/typing`: Korean against libhangul, Chinese (pinyin and zhuyin) and Japanese by lists, emoji by their names, then in fields, an area and a terminal; keys at random. `tests/typing/README.md` says how it was measured how often the first text is right |
| `tests/lang.sh`        | The desktop in other languages, `tools/lang`: plurals, numbers and dates of 18 languages against the `Intl` of node, files of translations that are broken, that no text of a program is missing in any language, sorting and finding, windows from right to left, and a random user in Arabic and Hebrew. `tests/lang/expected.js` makes the list to compare with |
| `tests/speech.sh`      | The voice, `tools/speech`: 800 words against the CMU Pronouncing Dictionary, numbers and signs, that what comes out is sound, texts made of anything, and the command `omg-say`. `tests/speech/README.md` says how it was measured whether it is understood |
| `tests/braille.sh`     | Texts in Braille, `tools/braille`: 19 languages against their official rules, that no two letters look alike, carets, and texts made of anything; from cells back to texts, as somebody writes them; the display, its keys, and imitated devices, also such that send nonsense. `tests/braille/README.md` says where the cells come from |
| `tests/folders.sh`     | Folders of other computers (`tools/folders`): the sums, ciphers and logins of SMB with the numbers of others, addresses and names; 3,000 talks with OpenSSH and Samba that were recorded, with something wrong in them (`tests/fixtures/folders/`); then mounted folders in memory, over SSH and from Samba 2.0.2 to 3.1.1 beside an ordinary disk, where random calls must give the same, the window of `omg-folder` with the keyboard, connections that are cut again and again, a server that says nothing any more, and a network that is not there (`neighbours.omg`) for `omg-folder find`. The mounted ones need root (on GitHub's machines `sudo`) and the last part Samba; they are skipped without. Linux x86-64 only |
| `tests/drag.sh`        | Dragging from one program to another on the window server of the OMG desktop, with a scripted user: files into the editor and the terminal, a word from one to the other, and two file managers that are killed while something is dragged. Linux x86-64 only |
| `tests/init.sh`        | The first program of OMG OS, with a directory instead of a machine: the order of services, crashes, services that do not stop, the `service` command, logs that would fill the disk, and requests that make no sense. Linux only |
| `tests/power.sh`       | Batteries, mains, lids and buttons (`tools/power`): the machine language of a computer's tables against the answers of Intel's interpreter, batteries that say nonsense against those of a real Linux kernel, a made-up notebook whose controller forgets commands or is gone, and 1,000 damaged tables. The tables come with their sources, so Intel's compiler is only needed to change them |
| `tests/bluetooth.sh`   | Keyboards, mice and headphones on Bluetooth (`tools/bluetooth`): the computations against those of Google's Bumble, the codec for sound with a decoder of its own, 40 situations with adapters and devices that are programs ([how](bluetooth/README.md)) and a clock of their own, messages that are damaged or that nobody has asked for, an adapter from Intel that compares its program with the file, the service with its command and with the sound server, and whether the part that listens to strangers really has nothing but its pipes. In a whole machine it is in `tests/os-net.sh` |
| `tests/touchpad.sh`    | Touchpads of notebooks (`tools/touchpad`): finding them in made-up tables of a computer, 19 kinds on a controller that a program imitates and that complains about what a driver must not do, what fingers mean (moving, tapping, dragging, scrolling, the ball of the thumb, typing), and 3,000 damaged descriptions |
| `tests/cron.sh`        | Tasks at set times: when each line of a table and each time of `at` comes, a service whose clock is moved through weeks, what it writes into the log, and requests that make no sense. Linux only |
| `tests/vi.sh`          | `vi`, `ex` and `view`: 298 key sequences and 125 commands on small texts (both tables were compared with vim), and what is on a terminal: paging, long lines, wide letters, questions, programs, a killed vi whose text comes back. Linux only |
| `tests/git.sh`         | `git`: 60 scripts, about 700 lines, whose output and what they leave behind is compared with what git 2.43.0 did ([how](../tools/git/README.md#how-it-was-compared)). Linux only |
| `tests/login.sh`       | Users of OMG OS: passwords compared with OpenSSL, `/etc/passwd` and its like, every request to the login service with the ones it has to refuse, and a new system with its first user, who adds a second one in the settings. A stand-in for the power service checks the lock before sleep from the launcher and when the lid closes, including a password typed before sleep. Everything as whoever runs the tests; that programs get another user is tested by root, and on OMG OS by `os-system` |
| `tests/files.sh`       | The file manager, `tools/apps/files`: hundreds of jobs at random that must not lose a file, on one disk and between two, the bin, undo, the search, what opens which file, a user who does things at random, and its window on a display. `tests/files/README.md` |
| `tests/help.sh`        | The help, `tools/help`, `tools/apps/help` and `man`: the texts, finding pages, the window with keys and mouse, `F1`, a user who does things at random, every real page at three widths, and whether the pages say what the programs do. `tests/help/README.md` |
| `tests/monitor.sh`     | The system monitor and the log viewer, `tools/apps/monitor` and `tools/apps/logs`: a `/proc` and logs made for the test, rates worked out by hand, both windows with keys and mouse, logs that are begun anew, a user who does things at random, a real program found and ended, and their windows on a display. `tests/monitor/README.md` |
| `tests/space.sh`       | What takes room on a disk, `tools/apps/space`: its sums compared with the simplest count there is and with `du`, throwing things away and emptying the bin with the keys, and a user who presses anything while files come and go |
| `tests/planned.sh`     | The window for tasks at set times, `tools/apps/planned`: that it changes one line of a crontab and leaves the others, all of it with the mouse and with the keys against the real service, whose clock is moved, other programs that change the same table at that moment, and a user who presses anything. Linux only |
| `tests/tryout.sh`      | The window "First try", `tools/apps/tryout`: a computer made of files, answers that are saved and found again, keys, the tone, and a user who presses anything |
| `tests/pictures.sh`    | The picture viewer, `tools/apps/pictures`: scaling and turning compared with slow ways of doing it, damaged and huge files, a helper that dies, the window with keys and mouse, animated pictures, a user who does things at random, and its window on a display. `tests/pictures/README.md` |
| `tests/films.sh`       | The film player, `tools/apps/films`, and the readers of films: films that say in every moment which picture and which sample it is, jumps, sound tracks, subtitles, damaged files, the window with keys and mouse, users who do things at random; and the program on the desktop's window server with its sound server |
| `tests/music.sh`       | The music player, `tools/apps/music`: every sample that is heard between songs, playlists, folders that are looked through, the window with keys and mouse, users who do things at random, the process that plays against the sound server (Linux on x86-64), and its window on a display. `tests/music/README.md` |
| `tests/archives.sh`    | Archives, `tools/lib/archives.omg` and what is under it: those of GNU tar, Info-ZIP and Python, random trees there and back, archives made to write outside their directory, sizes and places that lie, and archives that are cut off or have wrong bits at any place. The same for files that `xz`, `bzip2` and `zstd` have made, and for Brotli. Also on the VM and through C |
| `tests/pack.sh`        | `std/deflate`, `std/zlib`, `std/gzip` and `std/zstd` against Python's zlib, libzstd, the commands `gzip` and `zstd`, and node: both ways, whole and in pieces, every small size at every level, limits, damaged data, messages of WebSockets ([`tests/pack/README.md`](pack/README.md)). It says which of them are missing. `TEST_PACK_JOBS=40000` makes it longer |
| `tests/gameboy.sh`     | The program that plays Game Boy games, `tools/apps/gameboy`: patches, ZIP files, when pictures and sound come, saves and states, going back in time, the window with keys and mouse, a user who does things at random; and the program itself with the window server, the sound server and the file manager (Linux on x86-64). `tests/gameboy/README.md` |
| `tests/calculator.sh`  | The calculator, `tools/apps/calculator`: 1,500 sums and functions against answers of Python, nonsense, every key on its window, earlier sums, a user who does things at random, sums as arguments, and its window on a display. `tests/calculator/README.md` |
| `tests/keep.sh`        | Names and values on the disk that several programs share, `tools/lib/keep.omg`: cut off at each byte, damaged, a folder of somebody else, and four programs that change and tidy up one store at the same time, some of them stopped with force. |
| `tests/library.sh`     | The modules of `std/`: `tests/library/NAME_test.omg` runs in every way there is and has to print the same in each, `tests/library/NAME.sh` compares a module with another program that does the same. `LIBRARY="io log" tests/run.sh library` runs only those |
| `tests/work.sh`        | Programs of the kind that people run at work, `tests/work/`, written with nothing but the manual and `std/`: a web service with SQLite, two workers for its orders (copies, and one with tasks), the import of a price list, a tool for logs, one that sends log lines to a server, a web application with logins and uploads, one that keeps copies of a folder, one that finds broken links, and bills. HTTPS between all of them, with a certificate made for the tests. `all.omg` builds them and runs them together, kills some and lets a server refuse. `OMG_WORK=quick` takes less data. What they showed: [`docs/engineering/production`](../docs/engineering/production/README.md) |
| `tests/parts.sh`       | Documents that are a zip file full of XML, `tools/lib/xml.omg` and `tools/lib/parts.omg`: names and namespaces, character sets, packages of both kinds written and read again, macros and passwords that are seen, 4,000 damaged files, and made-up XML that Expat has to read in the same way. |
| `tests/installer.sh`   | The installer with a window, `tools/apps/installer`: every page with the mouse and the keys, only the right words begin it, disks that fail or are pulled out, and a user who does things at random, who must never get anything written. The disks are only in memory |
| `tests/sticks.sh`      | USB sticks, `tools/os/sticks` and its window `tools/apps/sticks`: opening, ejecting and erasing on a computer that is only pretended, every write that fails, a user with the mouse and the keys, and which sticks the login service calls encrypted. Sticks from 40 MB to 2 TB are made as files and judged by `fsck.fat`, mtools, `fsck.exfat`, sleuthkit, `sfdisk` and `cryptsetup` (skipped without them) |
| `tests/foreign.sh`     | Disks of Linux (ext4, ext3, ext2, btrfs, XFS, LUKS, LVM) and Windows (NTFS, FAT, exFAT, BitLocker), which `tools/os/foreign` reads: seventeen small ones, made by the real Linux, ntfs-3g, exfat-fuse and mtools (`tests/foreign/make.sh`), four of them after a crash, and eleven that are encrypted, must have the same files with the same contents, times and owners; read again after random changes they give errors and nothing else, and soon; questions with nonsense in them, and disks that were made to do harm. As root on Linux with FUSE they are mounted, and the same files looked at through the kernel; when the program is killed, nobody waits for it. NTFS is changed at random, too, also with damage on the disk, and every record, index and cluster is looked at afterwards; through the kernel random calls give the same as on an ordinary disk. On Windows, in CI, `chkdsk` looks at such disks (`tests/foreign/windows.ps1`) |
| `tests/crash.sh`       | Reports of crashes (`tools/crash`): what a kernel leaves behind becomes a report, once, also when the power goes in between; old reports go, and wrong settings are named. Also of a program that a signal has ended, from a core file that OMG OS has written: why, and who had called whom; who may read it, how many are kept, and 2,000 damaged files. That the kernel leaves all that is a part of `tests/os-boot.sh`. `tests/crash/README.md` |
| `tests/backup.sh`      | Backups, `tools/backup`, their window `tools/apps/backup`, and what the desktop does by itself: folders at random saved and given back while the disk goes away or loses its power at every single change, is full or damaged; files that change while they are read, lists that were made to do harm, the program killed again and again. Python's `zipfile` reads the ZIP files, and `recover.py` has to get the same files out |
| `tests/os.sh`          | The OMG-OS disk image (`tools/os/`), byte by byte: boot sectors, kernel, OMGFS, UEFI partition, VHD footer; files copied in and out of it and damage found with `tools/os/image.omg`; updates (`tests/update/`): damaged files, every write that fails or is lost, a power cut at each step, signatures checked by OpenSSL; the installer (`tools/os/install/`), which makes an image that `sfdisk` and `fsck.fat` find nothing wrong with, and refuses devices, links to them, and any answer but the right one; the same in the free space of a disk with another system, where no write that fails or is lost may change a byte of that one, and the entries of others in a firmware; encrypted disks (`tests/crypt/`): the ciphers with published examples, the kernel's AES against the one for programs, disks that `cryptsetup` made and that it opens, a power cut at each step of a new password, headers with anything in them (what needs `cryptsetup` is skipped without it); the HD Audio driver against made-up sound chips; what programs do with USB devices themselves, the kernel's code for that with up to three programs and a USB controller that is imitated down to its rings, which stops in the middle, meets errors, forgets things as QEMU's does or loses the device at any moment (`tests/os/usb_files.omg`); disks on USB that take one command at a time or several, fail, fall silent and are pulled out (`tests/os/usb_uas.omg`); filters of sockets, random ones, which must do what those of the running Linux do (`tests/os/bpf.omg`); how the kernel measures the processor's speed, with made-up measurements; the kernel's FAT and partition code as a Linux program (`tests/os/fat.omg`), whose disks `mkfs.fat` and `mkfs.exfat` make and `fsck.fat`, `mcopy`, `fsck.exfat` and The Sleuth Kit judge, after random changes, power cuts and damage; disks that somebody made to do harm, or that say something else when they are read again (`tests/os/hostile.omg`: nothing outside its memory is touched, no name leads out of the disk, and nothing takes long); the same for filesystems that programs look after, with a program that answers at random and often wrongly (`tests/os/fuse.omg`); the kernel's code for the network as a Linux program, and what a stranger can do to it with packets, those that did harm once and random ones (`tests/os/net.omg`, with `net_around.omg` for the rest of the kernel) (skipped without `dosfstools` and `mtools`, for exFAT without `exfatprogs` and `sleuthkit`); boots it in VirtualBox on Windows with `OMG_OS_LIVE_BOOT=1` |
| `tests/os-boot.sh`     | OMG-OS booted in QEMU: the kernel's self-test, commands typed on the emulated keyboard, a file kept across a reboot, shutdown, the power button, a screen dump, compiled OMG programs (`tests/fixtures/os/`) that use the system and ones that attack it, `omg` itself compiling a program there, full-screen programs (the `nano` editor and a game) driven by keys, programs that start programs, one in C among them (the same executables run on Linux, and both must print the same), a program that takes over the screen, the keyboard and the mouse, a `/bin/init` that is the first program, machines cut off while they write, other machine types, SATA, NVMe, virtio and virtio SCSI disks, USB keyboards, mice and sticks, sticks that lie to the driver or fall silent (`tests/fixtures/os/liar.omg`, over QEMU's usb-redir), USB disks that take several commands at a time, one of which stops doing so, FAT disks made on Linux and read there again, a disk with a GPT, disks with sectors of 4096 bytes, disks of Linux and Windows through `omg-mount`, filesystems that a program looks after and programs that hang, die or lie there (`tests/fixtures/os/ufuse.omg`), disks as files, which of two systems is started and by whom it is replaced when it does not work, repairing a disk that does not start, encrypted disks that ask for their password, an installation on an empty disk that then starts alone, refused where it would do harm and cut off half way, one beside a stand-in for Windows, after which each of them can be started and only OMG OS has changed on the disk, a start from UEFI, machines with several processor cores and up to 80 programs at once on them, sound that is recorded and listened to, sound cards on USB that check every sample (`tests/fixtures/os/usb_card.omg`), microphones, those on USB with a sound that counts, so that a missing sample shows, also through the sound server while something plays, one of these cards plugged in and pulled out while a program plays, its keys and those of a keyboard, a program that drives a PCI device itself, and one that uses a USB device (`tests/fixtures/os/uusb.omg` with the device of `usb_thing.omg`) and what `/sys` says about such a device, whose lines come from Linux 6.8 in the same QEMU, a kernel that panics, hangs or keeps its lock and says so to the next one, and a kernel broken on purpose. Skipped without `qemu-system-x86_64`, unless `OMG_OS_REQUIRE_QEMU=1` |
| `tests/os-arm.sh`      | The kernel for 64-bit ARM (`tools/os/kernel/arm`), which runs on the handheld RG35XXSP: its files are joined with the shared ones and written as C, which finds most of what a change of a shared file breaks there and needs nothing but `omg`. The numbers of its system calls are compared with Linux's headers. Then it starts in QEMU's machine `virt` with 1, 2 and 4 cores, and a C program (`tests/os-arm/first.c`) and 23 of the programs of `tests/fixtures/os/`, translated for ARM, print the same as on Linux. Three more are a debugger, a program with filters for its system calls and one that reads core files (`trace.c`, `filters.c`, `cores.c`): they look at the registers of ARM, so what they print is compared with what a Linux for ARM has said (`record.sh`). Another machine has controllers for USB (`usb.c`): a keyboard types, and a stick is read, written, pulled out while a file is open, and plugged in again. The rest is skipped without `clang`, `ld.lld`, `llvm-objcopy`, `aarch64-linux-gnu-gcc` and `qemu-system-aarch64`, unless `OMG_OS_REQUIRE_QEMU=1`. What only the handheld has is not tried here |
| `tests/os-self.sh`     | OMG-OS builds itself in QEMU: `omg` compiles its own source there, and the result builds a disk. Both have to be the same bytes as on Linux. Then another machine starts from the disk, and its kernel tests itself. Skipped like `os-boot` |
| `tests/os-net.sh`      | OMG-OS on a network: DHCP, `ping` and `fetch` from a web server on QEMU's own, then a program on the other end of the cable (`tests/os-net/`) that checks ARP, IP, ICMP, UDP, DHCP, DNS and TCP, and the same for IPv6 with its routers and neighbours, and loses, repeats, damages and forges packets, or has the same address. A machine with two cards, whose cable is moved, one whose card does not interrupt, one that uses a phone and an adapter on USB, which are pulled out (`usb_adapter.omg` imitates them), and one with an adapter for Wi-Fi (`usb_wifi.omg`), and one with an adapter for Bluetooth, on whose keyboard somebody types (`usb_bluetooth.omg`). It also calls a machine whose firewall lets only some callers in, and looks at what that tells routers about groups of machines. Two machines on one cable find each other by name. Also a machine whose clock is wrong, and three time servers, one of which is wrong too. Then programs that run on OMG-OS: a web server with 50 callers at once, the browser running a script from a trusted HTTPS server and rejecting an untrusted certificate with `openssl s_server`, and about 800 socket calls, half of them with IPv6, that must answer as they do on Linux. Skipped like `os-boot` |
| `tests/os-processors.sh` | OMG-OS on processors of other kinds: Bochs imitates a Core 2, a Core of 2015 and one of 2020, for which the kernel guards itself in different ways (`tools/os/kernel/apart.omg`, `guesses.omg`), and QEMU runs with page tables apart (`pti=on`). The programs for memory, threads, signals and debuggers have to say what they say on Linux, and a watched word right before a system call must not stop the kernel. Skipped like `os-boot`; without Bochs, its X display, Xvfb and SeaBIOS only the machine in QEMU runs |
| `tests/timed.sh`       | The time from the network, `tools/timed`: a made-up network with servers that are slow, silent, wrong or lying, and a clock that goes too fast, stands still or is set by somebody; then the program itself with servers on this computer, whose clock it leaves alone. In `tests/os-net.sh` it sets the clock of OMG OS. Linux only |
| `tests/os-ssh.sh`      | SSH inside OMG OS: a machine in QEMU runs `sshd`; this computer logs in with a key and with passwords, as root and as a user with a user's rights, copies files, uses a terminal and forwarded ports, and is called back; twenty logins must leave the memory as it was. Skipped like `os-boot` |
| `tests/os-system.sh`   | The disk with all of OMG OS (`tools/os/build_system.omg`), started in QEMU: the desktop comes up, the launcher starts a program, the editor, the word processor and the spreadsheet save what is typed, a user opens a private crash report in Logs, and inside the machine the file commands and the compiler do what they do on Linux, and two programs that play at once are in a recording of its sound card (`tests/os-system/inside.sh`). Skipped like `os-boot` |
| `tests/os-unix.sh`     | The scripts of `tests/unix.sh` inside OMG OS, in QEMU and in its own shell: the same answers as on Linux, except for what `tests/os-unix/NAME.differs` lists. `OS_UNIX="sed" tests/run.sh os-unix` runs only that script. Skipped like `os-boot` |
| `tests/os-develop.sh`  | The tests of the language server and of the debugger inside OMG OS, in QEMU: programs that hold others, sockets that are inherited, pipes that both sides wait at. Skipped like `os-boot` |
| `tests/os-install.sh`  | Installing from the desktop of OMG OS, in QEMU: the first user starts the installer, says their password, chooses an empty disk and types that it may be erased; a machine with that disk alone starts and asks who uses it. In between it is installed once more, in the free space of a disk with a stand-in for another system, of which nothing may change (needs `OVMF.fd` and `sfdisk`). Skipped like `os-boot` |
| `tests/os-sticks.sh`   | USB sticks in the desktop of OMG OS, in QEMU: the desktop offers to open an encrypted one, another one is erased and gets exFAT and a password, is written to and ejected, and logging out closes the first; then Linux tools look at both. The machine starts a second time with a stick and a disk of Windows, which Ada allows to be changed: one is ejected, the other one is written to before she logs out, and right before the machine is switched off. Skipped like `os-boot`, and without `cryptsetup`, dosfstools, mtools, exfatprogs and sleuthkit |
| `tests/os-stick.sh`    | OMG OS from a stick, for a try (`tools/os/stick`): packing and the report without a machine; then in QEMU a program with all rights that tries every way to write, while five other disks have to stay the same byte for byte; a kernel that stops, a firmware that leaves things switched on, a damaged stick, and the whole system. Skipped like `os-boot` |
| `tests/os-check.sh`    | `fsck` on OMG OS, in QEMU: the disk of the running system is checked while others write to it, taken from them and given back; then disks whose lists, contents and maps of free room are damaged are checked, repaired and used again, also the one that the machine runs from. Skipped like `os-boot` |
| `tests/os-backup.sh`   | `omg-backup` on OMG OS, in QEMU, with two USB sticks: one is pulled out while a version is written and plugged in again, the other one has too little room. Then `fsck` looks at both and `recover.py` gets the files out. Skipped like `os-boot`, and without dosfstools, mtools, exfatprogs and sleuthkit |
| `tests/web.sh`         | The website's pages that `web/pages.omg` makes from `docs/`: its reader of Markdown case by case, every link in them, and that a link to nowhere stops it. Then the browser bundles: built by `scripts/build-web.sh`, then loaded and run the way the site's playground loads them (`tests/web-bundles.mjs`): the playground bundle, every stage of the explorer bundle, and the JavaScript the explorer generates, linked with the runtime. The bundles need `node` |
| `tests/scripts.sh`     | `scripts/ci-systems.sh`, which decides what a pull request is tested with, and `scripts/ci-tested.sh`, which finds out whether the same files were tested before; that each suite is in one part of `run.sh --part`; and that `side_by_side` adds up counts and notices a suite that stops early; and that `scripts/cc-cache/cc`, which keeps what the C compiler made on the macOS machines of CI, compiles whatever is new and nothing twice; and that `scripts/check-bin.sh` finds binaries that are not from the source, also one that copies itself |
| `tests/docs.sh`        | The Markdown pages: every relative link and heading exists, and no page holds a template tag that would stop the website from building (`tests/docs/check.omg`) |
| `tests/manual.sh`      | The manual that is made or run: `docs/std` is what the comments in `std/` say, their examples give what they promise (machine code, interpreter, JavaScript), and the programs in the guide, the README and the manual print what the pages show (`tools/doc`). The pages are not tried on Windows, because their commands are for a Unix shell |
| `tests/fetch.sh`       | Connections (`std/net`) and the HTTP client (`std/fetch`): answers in odd shapes from a connection that is a list of bytes, a server in Python that lies as it is told (`tests/fetch/liar.py`), the servers of Node, Go and Python, a small proxy, time limits, cookies, redirects, files. The parts that read answers are in `tests/conformance/std_fetch.omg`. Ports 21001 to 21009 |
| `tests/websocket.sh`   | WebSockets (`std/websocket`) over real connections: the client at a server in Python that packs, lies, is silent or goes away (`tests/websocket/server.py`), the server with good and bad visitors, 50 at once, Node's client and, where there is Playwright, Chromium's, and 20,000 conversations with damage in them. The protocol alone is in `tests/conformance/websocket.omg`. How to run Autobahn's cases is in the script |
| `tests/process.sh`     | Programs that a program starts: `process_start`, `process_wait`, `process_stop`, `process_kill`, `process_event` and the signals, with pipes, files, a directory, an environment and a process group of their own, `std/process`, `fork` beside them; sockets that are a file on this machine; `tcp_poll` with pipes and files. On the VM, built, and through C (`tests/process/*.omg`) |
| `tests/release.sh`     | The notes that `scripts/release-notes.omg` takes out of the changelog. The files of a release are built and tried by the Release workflow instead (`docs/agents/releasing.md`) |
| `tests/gdb.sh`         | Debug information (`omg --build --debug`): what gdb and readelf find in a program, in a raw-mode one and in the file beside a kernel image. The parts for gdb and readelf need them installed; programs for ARM and Windows are looked at from Linux with `qemu-user` and `gdb-multiarch`, and with Wine, `gdb-mingw-w64` and `gdb-mingw-w64-target` |
| `tests/macos.sh`       | Machine code for macOS, on Linux: the corpus, the programs in `tests/process/` and `omg` itself in `tests/macos/machrun.c`, a stand-in for macOS. It needs `gcc-aarch64-linux-gnu` and `qemu-user`, or a 64-bit ARM machine. Both there and on a Mac the profiler interrupts a library using x20. A Mac also checks the signature and profiles sleeping and writing programs 3 times each (1,000 on GitHub). Set `OMG_MAC_PROFILES` to choose the count. |
| `tests/pkg.sh`         | `omg-pkg` (`tools/pkg`): its modules one by one (names, versions, `omg.toml`, the choice of versions, signatures against RFC 8032 and 151 questions of Project Wycheproof, archives and lists made to do harm); then the program from end to end in a home of its own, with a source in a directory and behind a web server on this computer that hands out changed archives, old lists and other people's; an upgrade cut off after each step; packages from Git repositories, on a small server that also answers what no honest one would (`tests/pkg/git.sh`); a public list from its beginning to a change of keys, with authors, a keeper and somebody who tries to cheat (`tests/pkg/list.sh`). `tests/pkg/web.sh COMMIT` is no suite: it uses GitHub, GitLab, SourceHut and Bitbucket, and compares what comes with `git` |
| `tests/raw.sh`         | Raw mode ([docs/12-raw-mode.md](../docs/12-raw-mode.md)): programs built with `--build --raw` and run on Linux, the same through C on x86-64 and (with `gcc-aarch64-linux-gnu` and `qemu-user`) on 64-bit ARM, the bytes of the privileged instructions, the 256 interrupt stubs of a kernel image, and mistakes reported with their line |
| `tests/handheld-saves.sh` | How the handheld saves (`tools/rg35xxsp/omg_bare_saves.h`): right after each other, on a card that fails, cut off at any moment. Also how it sleeps, and that it mixes pictures as `tools/gb/blend.omg` does. On Linux with a C compiler |
| `tests/handheld-card.sh`  | The handheld's card: one image for all sizes (`tools/rg35xxsp/card/empty.sh`), and the first start that makes room for the whole card (`tools/rg35xxsp/omg_bare_grow.h`), with files as cards of 8 GB to 3 TB, cut off or refused after each write, and cards that it must not touch. `fsck.fat` judges them. Skipped without `mtools` and `dosfstools`, unless `OMG_OS_REQUIRE_QEMU=1` |
| `tests/bench.sh`       | The benchmark programs in `benchmarks/` build, run and give the right answers. It does not judge the times. A toolchain made slow on purpose has to be noticed when two are compared |
| `tests/parity.sh`      | The compiler compiled vs interpreted (same bytecode for its own source); every example built vs interpreted, through C, and as JS |
| `tests/rebuild.sh`     | The toolchain rebuilds itself, writes the same C for itself afterwards, gives the same file, byte for byte, the second time, and writes the `omg` and `omg.exe` that are in git, whatever system this is. It replaces `bin/omg`, so it runs last and alone |
| `tests/types.sh`       | Types that are written, and `omg --check`: two programs whose mistakes must be reported in the words beside them (`wrong.omg` with types, `flow.omg` without), one that uses what is outdated, some 200 programs of this repository about which it must say nothing, and its tables of what operators and builtins take against what they do take |
| `tests/kinds.sh`       | What the back ends take for certain about the kinds of values (`src/backends/kinds.omg`), checked behind every instruction while the conformance programs run on the VM |
| `tests/sanitize.sh`    | Not part of a plain `run.sh`; `tests/run.sh sanitize` runs it, and so does CI on Linux. The corpus, the examples and random programs through C with AddressSanitizer and UndefinedBehaviorSanitizer |
| `tests/standalone.sh`  | Not part of `run.sh`. The toolchain with nothing else installed: self-rebuild, byte-identical second rebuild, the corpus interpreted and built, executables for the other system. CI runs it in a bare container and on a Windows machine with compilers taken off `PATH` |
| `tests/smoke.sh`       | Not part of `run.sh` or CI. The frozen Rust runtime's own self-check, for use after building it by hand (see `rust/README.md`) |

## Adding a test

Each `*.sh` file is a standalone bash script that sources `lib.sh`. The
helpers you'll use most:

```sh
section "Group label"                     # pretty section header

# Compare a string to expected.
assert_eq "name" "expected" "actual"

# Run a command and compare its stdout.
assert_stdout "name" "expected" path/to/binary args...

# Same, but capture stderr too.
assert_combined "name" "expected" path/to/binary args...

# Run a command and check its exit code.
assert_exit_code "name" 0 path/to/binary args...

# Substring match (handy for help text, error messages).
assert_contains "name" "needle" "$haystack"
```

A typical pattern:

```sh
section "My new feature"

cat > "$TMPDIR_TEST/myfeature.omg" <<'EOF'
;;;omg
emit "hello"
EOF

assert_stdout "feature works interpreted" "hello" "$OMG_NATIVE" --vm "$TMPDIR_TEST/myfeature.omg"

"$OMG_NATIVE" --build "$TMPDIR_TEST/myfeature.omg" "$TMPDIR_TEST/myfeature" >/dev/null
assert_stdout "feature works built"       "hello" "$TMPDIR_TEST/myfeature"
```

`$TMPDIR_TEST` is created and cleaned up by the runner — drop your
fixtures there.

A new suite goes into one of the two lists in `run.sh`. For many slow
checks of the same kind, write one as a function and hand the cases to
`side_by_side`, as `conformance.sh` and `parity.sh` do:

```sh
check_one() { assert_stdout "$1 runs" "ok" "$OMG_NATIVE" "$1"; }
side_by_side check_one tests/myfeature/*.omg
```

## Convention

- **Use real builtins / real binaries.** Tests should exercise the
  shipped tools, not mocks.
- **Test through every applicable path** for behavioural tests
  (interpreted and built, at least) — divergences between paths are
  exactly the bugs we want to catch early. If the behaviour belongs to
  the language rather than to one tool, put it in `tests/conformance/`
  instead: it then runs every way automatically.
- **Keep tests deterministic.** No timing-dependent checks; no
  network beyond localhost; no system state outside `$TMPDIR_TEST`.
  Other suites run at the same time: listen on a port no other suite
  uses.
- **Name tests for what they assert**, not what they do
  (`"persistent state survives turns"` not `"defines proc on turn 1
  then calls it on turn 2"`).

## Adding a regression test

When you fix a bug, drop a new test into `regression.sh`. Each test
should have a one-paragraph comment explaining the bug — those
comments are the institutional memory of why the test exists.
