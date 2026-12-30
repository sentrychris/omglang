# Changelog

What changed, newest first. The first release is 0.2.0. What came before
it is grouped by the month it reached `main`, and until 2026-11 only the
larger changes are listed; the pull requests have the rest.

## Unreleased

- `d["port"] ?? 8080`, `opts.color ?? "red"` and `args[1] ?? "."` give the second value when the key, the field
  or the index is not there. **`??` no longer raises a KeyError or an IndexError for its last step.**
- L65, first part. `defer file_close(f)` or `defer { ... }` does something when the block it stands in
  ends, whether at its last line, with `return`, `break` or `continue`, or by an error; the last one is
  done first ([ADR 85](docs/adr/0085-defer.md)).
- L71, first part. Kinds of errors can have parts: `raise("FileError.NotFound", text)`, and
  `except err: FileError` takes them all
  ([ADR 93](docs/adr/0093-kinds-of-errors-have-parts.md)).
- **`int("x")` and `float("x")` raise a ValueError, no longer a TypeError.**
- L60, first part. The REPL shows the value of an expression, and a line can be edited: arrow keys, the
  lines typed before, and Tab for names. `omg --version` says `omg 0.3.1`. There are hints for `const`,
  `let`, `var`, `elseif`, `pass` and backticks.
- L69. Errors at run time say the column, not only the line, and put a mark under the place:
  `File "a.omg", line 4, column 22, in f`, with `omg FILE`, `--vm`, built programs, through C and as
  JavaScript ([ADR 90](docs/adr/0090-a-place-is-a-line-and-a-column.md)). **The format of `.omgb` files has
  the version 0x000201: files made by an older omg have to be made again.**
- L61, first part. Types have names: `type Json := None | Int | String | [Json] | {Json}`, for the file and for
  those that import it. `proc(Int, String): Bool` is a type, and patterns, loops and comprehensions can have
  types ([ADR 75](docs/adr/0075-types-for-whole-programs.md)). A typed variable in `for k: Int, v in x` is
  tested, which it was not.
- L51, L70. `omg-debug` goes through a program in OMG line by line: places to stop, steps, what called what, what is
  in the variables, and changing them; for the terminal, and for editors that speak the Debug Adapter Protocol
  ([guide](tools/debugger/README.md), [ADR 65](docs/adr/0065-a-debugger-of-our-own.md)). On Linux and OMG OS on x86-64
  the program runs as machine code, and one that runs already can be taken hold of. On Windows, macOS and ARM, or with
  `--vm`, the bytecode interpreter runs it, with the same commands
  ([ADR 92](docs/adr/0092-the-debugger-on-every-system.md)).
  - A program no longer ends, or stands for ever, when its debugger goes or a pause comes while a proc ends with a call,
    and `next` stops after `return f()`.
- L57. **VS Code has a debugger, and the same language server as every other editor**, written in OMG and carried as
  JavaScript, so nothing has to be installed ([ADR 91](docs/adr/0091-one-language-server.md)). On a file of 10,700
  lines problems come 16 ms after a key instead of 93, and it takes 286 MB instead of 5,400. It shows several syntax
  errors at once, wrong kinds of values, and errors of a program that has run.
- L66. [Packages](docs/13-packages.md) come straight from Git repositories: `omg-pkg add
  https://github.com/ada/shapes`, or `install` for programs. A version is a tag like `v1.2.0`, and `omg.lock` keeps
  the commit and the hash of the files. `omg-pkg publish` sends a package to a public list, signed by its author,
  `withdraw` takes a version back, and `omg-index` keeps [such a list](docs/14-keeping-a-list.md) without a server.
  **No public list is set up yet.** omg-pkg says what the code of a package can do outside of the program, and when a
  new version can do more.
  - `omg-pkg check` names versions in use that were withdrawn. A version from a public list that is less than three
    days old is left alone while an older one will do, also one that a package needs.
  - A package whose code imports files outside of itself, or a package that it does not name, is refused, and so is a
    project whose `packages` is a link. `upgrade` also asks when something that a program needs has another author.
- `omg-pkg`, `omg-lsp` and `omg-debug` lie beside `omg` in the releases. The archive with C source has `omg-pkg.c`,
  too: as bytecode `omg-pkg` needs a minute for one request over https there, compiled half a second.
- Windows: a program that waits for a pipe and a connection at the same time hears of the pipe.
- L60, second part. A [guide](docs/guide/README.md) from the first line to a window, a
  [page for each module](docs/std/README.md) of the library with examples that the tests run, and
  [all built-in functions](docs/built-in-functions.md) on one page.
- L60. More in the library: `std/random.omg`, `std/term.omg`, `std/ui.omg`, and what everyday programs were
  missing in str, list, dict, files, cli, math and set.
- The name of a proc of the top level is a value above the proc, too: `table := {add: add}` can stand
  above `proc add`.
- `omg --build --target c` takes the compiler from `CC` and more options from `CFLAGS`. Programs made
  through C are smaller (omg itself 6 % fewer lines of C), and calls of a value take about 40 % less time.
- L72. **A name that nothing declares is an error before the program runs**: `emit totel` without a `totel`, also in
  a line that never runs, in a type, and `module.name` where the module has no such name. All of them in all files
  are shown at once, each with its place and what was probably meant. **A program with such a name in a line that it
  never reached does not start any more.** `str.newer ?? older` still asks whether a module has a name
  ([ADR 95](docs/adr/0095-a-name-that-nothing-declares.md)).
- L73. The name of a builtin is a value, as that of a proc is: `list.map(words, length)`
  ([ADR 98](docs/adr/0098-the-name-of-a-builtin-is-a-value.md)).
- L67, first part. Macs with Intel processors: `omg --build --target macos-x64` makes programs for them without a C
  compiler, and a release has an `omg` for them.
- L60. `std/regex` is written anew ([ADR 97](docs/adr/0097-patterns-as-everywhere-else.md)): groups (`m.groups`, `m.named`),
  counts (`{2,4}`), lazy repetitions, `\b`, ignoring case, `whole`, `escape`, and a proc as replacement. **Of several
  matches at one place it takes the first way that works and no longer the longest** (`a|ab` finds `a` in `ab`). `{`
  begins a count, `\b`, `\A`, `\z`, `\x41` and `\u0041` have a meaning, and unknown ones such as `\q` are a ValueError.
- L60. Files and folders that have to be there as options of `std/cli`; examples that do something useful
  (`access_log`, `site`, `duplicates`, `flashcards`, `habits`); hints for some 40 things that people write who come from
  Python, JavaScript, C or Go. A release brings `std/ui`: a program with a window can be written, run and built from
  the archive alone.
- L52. Machine code finds a method that several kinds of objects have, and several fields of one object, together
  ([ADR 96](docs/adr/0096-fields-of-one-object-are-found-together.md)): `nbody` takes 13 ms where it took 28, the benchmark with
  objects 34 where it took 49. `a.b += c` and `a[i] += c` read what stands left of the dot or in the brackets once.
- Repaired in machine code: `if q ? p == 1 : false or p { ... }` ran its block for an empty text, list or dict
  and for `-0.0`.
- `omg --check` counts a test of an item (`if type_of(rows[0]) == 6 { ... }`), and no longer calls `x.m()` wrong
  where x is a `{Int}` that holds an object.
- A traceback that leaves calls out counted one too many. `file_truncate()` works as JavaScript on Windows
  for a file that was opened to append.
- L54. `omg --check` follows values through the whole program, also where no types are written: a
  field that no object there has, a key that nothing puts into a dict, too few arguments for a proc
  that is called through a variable, an operator for kinds that it does not take. It says only what
  fails for everything that can get to a line. It also names a class in a type that does not exist,
  also inside of `[...]` and `{...}`.
- L55. Errors say what was probably meant (`Key 'nmae' not found (did you mean 'name'?)`), also for words
  of other languages, a missing `self.` and a module that is not imported. Errors about kinds say
  which kind there was. Tracebacks show the line of the source under each place, and 40 places at most.
- L46. A traceback stays whole when a handler catches other errors.
- L37. The toolchain, `tools/lib` and `tools/ui` have types.
- L52, first part. Faster compiled programs, the least of five runs each: the browser's JavaScript engine
  180 ms in place of 207, a page in the browser 770 in place of 823, `md2html` 35.4 in place of 39.5.
  Keys of dicts are found by code written by hand, and a loop takes for granted what an interpreter
  keeps in its variables.
- L52, second part. `self.text := self.text + more` and `xs[i] += more` no longer copy the whole text
  (100,000 letters 4 ms in place of 151). Large lists grow without being copied (six million numbers
  about 40 ms in place of 120), 400 pictures of 3 MB one after another take 50 ms in place of 380, and
  unpacking gzip 15.7 % fewer instructions. On 64-bit ARM a GBA game takes 16.2 % fewer
  instructions, scripts 8.1, films 5.8: counted in QEMU, not timed on an ARM processor.
- L52, third part. What is only looked at, as in `grid[y][x]` or `length(o.name)`, is not counted any
  more: multiplying matrices 80 ms in place of 94, trees 202 in place of 228, a page in the browser 595
  in place of 621 (the least of seven runs). Programs are about 2 % smaller.
- L38. Programs on Windows can copy themselves (`fork()`), as on Linux and macOS: `std/workers` shares
  work among all processors, and `tcp_pair()` and shared memory work. Tested in Wine; a copy takes
  about 75 ms there ([ADR 71](docs/adr/0071-copies-on-windows.md)).
- L58. `omg --build --many LIST OUT` builds several programs into one file, which is then the one whose
  name it was started with. The 75 programs of OMG OS take 114 MB like that, and 466 by themselves
  (the system does not use it yet). Every program is about 5.5 % smaller, because its table of lines is
  ([ADR 72](docs/adr/0072-several-programs-in-one-file.md)).
- L22. Programs that are built through C give back all memory after a caught error, as machine code does.
- `omg --build --steps` builds a program that a debugger can go through line by line, with its variables.
- L53, first part. Mistakes in the compiler, found with programs made at random. These gave wrong
  results without a word:
  - Of two procs with one name in different branches always the last one ran. **A name that is declared
    twice at the top level is a SyntaxError now, whatever declares it.**
  - After `f := memo(f)` every call of `f` went on calling the old proc.
  - In machine code and C, a proc with the name of a variable or of an import.
  - A closure in a loop that ends with another loop kept the variable of the last turn.
  - A call above a proc that stands in an `if` was not checked for its number of arguments, and could
    damage the stack.
  - `math.atan(-0.0)` and `math.atan2` with a -0.0 gave the angle of the other side.
  - JavaScript: two handles that write to one file lost each other's lines, and a file that nobody
    closed stayed empty. Through C others did not see what was written until `file_close`.
- L56. On macOS `omg FILE` ran large programs on the interpreter without a word. Two of them with a small job
  take 2 and 3 seconds now, and did not finish in 10 before.
- An imported file, or an import, can be called `args` without taking the program's arguments away.
- `iconv` knows its long options, `git COMMAND -h` works outside of a repository, and `omg --fmt` leaves a
  comment under the one that it goes on with.
- L71. **What the system refuses is a FileError, NetError, ProcessError or SystemError, no longer a ValueError**, with a second
  name that says what went wrong: `FileError.NotFound`, `NetError.Refused`, `SystemError.Limit`. `except e: FileError` takes
  all of its parts, `except e: ValueError | FileError` works before and after. `read_file` no longer raises a
  ModuleImportError. `std/errors` takes an error apart ([ADR 93](docs/adr/0093-kinds-of-errors-have-parts.md)).
- L78. **A call with a wrong number of values is an error before the program runs**, also of a built-in function or a proc
  in another file, wherever it stands ([ADR 107](docs/adr/0107-a-wrong-number-of-values.md)).
- L78. **A file runs where an import of it is first reached.** When its first import was passed over, as in an `if`, it never
  ran, and later ones had only its procs. `if false { import "nothing" }` is an error
  ([ADR 108](docs/adr/0108-an-import-runs-where-it-is-reached.md)).
- L65, second part. A class can say what `+`, `==`, `<`, `a[k]`, `for`, `length` and a text do with its objects, with
  methods called `__add__`, `__eq__`, `__cmp__`, `__getitem__`, `__iter__`, `__len__`, `__str__` and so on. `same(a, b)`
  says whether two things are one and the same. **A method whose name begins and ends with `__` and that no operator asks is a
  SyntaxError. An object is shown as `P {x: 1}` and a class as `<class P>`** ([ADR 80](docs/adr/0080-operators-for-classes.md)).
- L61, second part. Fields of classes can have types: `alloc legs: Int := 4`, `alloc owner: Person?`. Every store into them
  is tested, and `omg --check` and the language server know them.
- L74. `omg --test` runs each proc whose name begins with `test_`, and says which failed, where, and with which values;
  `--only TEXT` runs some of them ([ADR 99](docs/adr/0099-tests-are-procs.md)).
- L75. `omg --cover FILE` runs a program and says which of its statements never ran. `omg --test --cover` does it for tests,
  `--lcov` writes a file for editors and web sites, `--at-least N` fails below N percent
  ([ADR 100](docs/adr/0100-which-statements-ran.md)).
- L68. The rules of the language are [written down](docs/spec/README.md), each with an example that the tests run on every
  back end; what stays from version to version ([ADR 83](docs/adr/0083-what-stays.md)); and
  [what production grade means and what is missing](docs/production.md).
- L67. OMG installs with one line on Linux, macOS and Windows ([how](docs/01-quickstart.md)). A release has packages for
  Debian, Fedora, Arch Linux, winget, Homebrew and Scoop. **They are not in the lists of these yet.**
- L67. An action for GitHub puts omg on the PATH of a job on Linux, Windows and macOS: `uses: sentrychris/omglang@main`
  ([how](docs/01-quickstart.md)). It uses the same scripts as the line for a person's own computer.
- L67. omg runs on Windows on ARM without translation, and makes programs for it: `--target windows-arm64`.
- L67. Windows: programs can give others a terminal (`pty_spawn` and its kin), and `omg --build --window` makes a program without an
  empty terminal beside it. **Enter is `"\n"` in raw mode, no longer `"\r"`, and `executable_path()` is the file at the end of a
  link.** macOS: windows, sound, and `--debug` for lldb.
- L60. `traceback()` gives the calls and lines where the error came from that was caught last. The guide has pages about
  classes and about a project of several files with tests. About 110 more hints: procs of the library without their import, and
  methods of other languages such as `xs.forEach` and `s.join(xs)`. `omg --helo` says what was probably meant.
- L62, first step: every back end has coroutines, of which tasks and generators are being made
  ([ADR 76](docs/adr/0076-tasks.md)). **An `except` that names no kinds does not take a `CancelledError`.**
- C libraries (`ffi_*`) work with `omg --vm`, with `--profile` and in the REPL on Linux too.
- **`x is C` asks for the class itself; a copy of a class no longer counts.** More items than there is memory for are a
  `SystemError.Limit` that can be caught. `time.format(ms, "YYYY-MM-DD")` is a ValueError that says how it is written.
- Repaired in machine code: `a.n += h()` wrote into the wrong place when `h` gave `a` another dict. In raw mode
  `alloc X := A ? 1 : 2` was always 2.
- Repaired: long programs compile by their length. A list of 40,000 items took 2,341 ms and takes 97, a dict with as many keys
  8,949 and 213, a `match` with 10,000 texts 7,048 and 163 (Linux x86-64, one run each). Through C a proc with 80
  `try` took gcc more than 100 s and takes 4.
- Repaired in `omg --build`: it replaces a program that is running, nobody can start a half-written one, and a full disk leaves
  the old one.
- Repaired in the compiler: an `import` in `finally` or `defer`; a program with a method called `call` or `id`, or with a proc of
  its own called `length`; a second error for a `defer` behind a syntax error; the REPL after an error in a line. A program
  that begins with a byte order mark runs. `omg --check` no longer refuses `a.x ?? b.y ?? z`.
- Repaired in JavaScript: a program whose output goes to one that stops reading (`prog | head`) ends; `emit` says when the
  disk is full; `bytes_to_string` keeps a byte order mark.
- std/json reads with 28 % and writes with 34 % fewer instructions, and `a[b] ?? c` is one search: a program that counts
  words needs 193 instructions for each and not 370 (counted, Linux x86-64).
- G63. A word processor, `omg-writer`: text with styles, lists, tables, pictures, notes, headers,
  columns and pages, with undo, printing and PDF. It opens and saves `.docx` and `.odt`; what a
  document has and it cannot keep (drawings, charts, formulas) it
  names when it opens the file and again before it saves. Macros are neither run nor kept
  ([guide](tools/apps/writer/README.md), [ADR 55](docs/adr/0055-a-word-processor.md)). Its pages were
  compared with those of LibreOffice over 3,033 of its test documents: 95 of 100 have as many. No file of
  it has been opened in Word.
  - Carlito and Caladea come with it, fonts as wide as Calibri and Cambria (3 MB).
- At the first start of OMG OS, Enter after the name goes on to the password. It made the user at once,
  without a password and without a word.
- G70, first part. The word processor keeps comments and suggested changes of `.docx` and `.odt`, and
  makes them: a menu "Review", a list beside the pages, `F8` from one to the next, accept or refuse one or
  all. Paper and PDF show suggestions only when the user wants that. What a file has no place for is said
  before it is saved ([guide](tools/apps/writer/README.md#comments-and-suggested-changes)).
- G62. A spreadsheet, `omg-sheets`, with 497 functions, undo, sorting, filters, notes, printing and PDF.
  It opens and saves `.xlsx`, `.ods` and `.csv`, and names what a file has that it cannot keep
  (charts, pictures, pivot tables) before it saves. Macros are never run
  ([guide](tools/apps/sheets/README.md), [the engine](tools/sheet/README.md),
  [ADR 54](docs/adr/0054-a-spreadsheet.md)). 758 test files of LibreOffice were saved here and shown there:
  99.4 % of 397,000 cells look the same. No file of it has been opened in Excel.
- G64. A calendar and an address book ([guide](tools/calendar/README.md)): the windows Calendar (month,
  week, day, list) and Contacts, and the command `omg-agenda`. Events repeat, in the time zones of other
  places too, and one time, the later ones or all can be changed. Reminders come as messages of the
  desktop, also while no window is open, and the month of the clock in the bar shows what there is.
  Files with `.ics` and `.vcf` are read and written, and calendars published on the web can be
  subscribed to. Both keep in step with servers over CalDAV and CardDAV and work without a network: a
  change on both sides is joined field by field
  ([ADR 56](docs/adr/0056-calendars-are-files-that-programs-share.md)). Mail finds addresses in the same
  address books, and invitations go through both programs. Google and Microsoft cannot be kept in step
  with, and no account of a real provider has been tried.
- G71, first piece. In the spreadsheet the look of a cell can depend on its value: rules for values,
  texts, dates, the largest, the average, what is there twice, or a formula; colours on a scale, bars, and
  22 sets of small pictures. They are read from and written to `.xlsx` and `.ods`. 320 books made at
  random had the same colours here and in LibreOffice 24.2 in all 198,412 cells that were compared; what
  is known to differ is [listed](tests/sheet/README.md#looks-that-depend-on-values). Not compared with
  Excel. One cell at the very end of a sheet no longer makes finding, sorting, moving, printing and
  `.csv` hang.
- G69, first part. The calendar has a list of tasks with dates, reminders and levels, in the window, in
  `omg-agenda` and in step with servers; reminders of birthdays; months, weeks, days, lists and tasks on
  paper or as a PDF; and "Find a time…", which asks a server when those who are invited are busy.
  Repaired: a second note, title or picture of a card and a second person of a `.vcf` stay when it is
  changed; an older file or answer does not replace what is newer; a rule with a huge number of times does
  not keep the calendar busy; addresses of other computers are asked with encryption only.
- Repaired in what opens and saves documents: what is not saved is kept when the desktop crashes (word
  processor, mail). The old document stays whole when the disk is full, also when it has a second name,
  and one of somebody else stays theirs. The word processor names everything that it cannot keep, also
  what it has never heard of, and small damaged documents cannot fill the memory.
- Mail no longer goes offline for a few seconds when two mails come shortly after each other and a rule
  moves them.
- G66. OMG Code, an editor for projects in OMG on OMG OS and Linux: mistakes while one writes,
  completion, renaming, searching in all files, running, a debugger, git and terminals
  ([guide](tools/apps/code/README.md)). Opening a folder starts no program that the folder names, and
  replacing everywhere, renaming and repairs never write over what was typed meanwhile. Nobody has worked with
  it for days yet.
- G67. The words in scans, photos of letters and PDF documents that are only pictures can be read
  ([guide](tools/ocr/README.md), [ADR 66](docs/adr/0066-reading-scans.md)). The command `ocr` gives the text, or
  writes it behind the picture of a PDF document, so that every program can search in it. The document viewer
  reads such pages by itself, and the scanner window and `scan -w` save documents that can be searched. 20
  languages in 10 scripts, and nothing leaves the computer. The networks come from Tesseract (13 MB), all
  around them is written in OMG. No handwriting, and no Japanese or Chinese from top to bottom.
- D8. Bluetooth keyboards, mice, headphones and loudspeakers: a driver for adapters on USB, with Intel's
  program for the one in the first laptop, for classic Bluetooth and Bluetooth LE; the command
  `omg-bluetooth`, and a page in the settings that the screen reader reads. Headphones are a sound card like
  any other: one volume for both, their buttons are for the music player, and films wait for the sound. A
  keyboard that was paired without comparing a number is called that. It is two programs: what strangers
  send is read by one without rights, which never has a key of a device
  ([guide](tools/bluetooth/README.md), [ADR 68](docs/adr/0068-bluetooth-in-two-programs.md)). Tried with
  Google's Bumble and with adapters and devices that programs of our own imitate. **No real adapter or
  device has been tried, and nobody has listened to it.** No microphones of headsets, and no codec but SBC.
- K50. Wi-Fi: Intel's cards up to Wi-Fi 6E work: AX200, AX201, AX101, AX210 and AX211, and the older ones
  (Wireless-AC 9461 to 9560) beside newer processors too, up to the 14th generation. They speak 802.11ac
  and 802.11n, not 802.11ax, and not on 6 GHz. Those with two antennas send two frames at once: up to
  867 Mbit/s in the air. Tried with imitated cards only, which Linux's own driver takes for real.
- K64. Disks of Macs can be read: APFS and HFS+ ("Mac OS Extended"), also encrypted with a password or a
  recovery key, with files that macOS packed, and after they were pulled out without ejecting. So can
  disks that Macs encrypted before APFS (FileVault 2). On a disk of Time Machine each backup is a folder
  in `Time Machine`; older states on other disks are in the hidden `.snapshots`
  ([guide](tools/os/foreign/README.md)). Compared with macOS 15 on Macs of GitHub: 39,000 files of its own
  disk and older states of it, and 50 small disks. No disk that somebody works with has been tried.
  Nothing is written. The built-in disk of a Mac with Apple's chip (T2, M1 and later) can only be read by
  that Mac.
- G54. The film player opens recordings of television and camcorders (`.ts`, `.mts`, `.m2ts`): interlaced H.264,
  MPEG-2 and MPEG-1, MP2 sound, and the subtitles of television (DVB). Where pieces of a recording are
  missing, the picture is filled from the one before. The file manager tells such a `.ts` file from a
  program in TypeScript by what is in it. The player no longer stands still when subtitles lie far ahead
  of their sound. Not there: interlaced films show combs at moving edges; DTS, `.mpg`, `.vob`, teletext.
- K40. Files on disks of Windows that are packed as its own programs ("Compact OS", `compact /exe`) can be
  read, and changed: they are unpacked first, as Windows does it. 8,700 files that Windows Server 2025 and
  Windows 11 packed had the same contents, and `chkdsk` found nothing wrong on 44 disks with such files
  after random changes.
  Packed files whose pieces are damaged or end too early give an error now, where some gave wrong
  contents; so does damage in the journal of an HFS+. Files packed with LZVN or LZFSE have no sums:
  damage in those can still go unnoticed.
- A file name with more than 255 bytes (from 86 Chinese or Japanese characters on) no longer hides its
  file or its whole folder, on disks of Windows and Macs and in folders of other computers: it is cut and
  gets a number, and the file can be opened, renamed and removed.
- K63. When a disk of OMG OS should be checked, or cannot be written to any more, the desktop says so,
  with a button that opens a terminal with `admin fsck`.
- K63. `mount -t tmpfs` puts an empty directory that is only in memory over another one, with Linux's
  options for its size, the number of files, mode and owner; `remount` changes them.
- K52. Files have extended attributes, and times at which they were used last, as with Linux's `relatime`.
  Programs find `O_PATH`, `O_TMPFILE`, handles of files, `openat2`, names that change places in one step
  (`RENAME_EXCHANGE`), pieces of code that begin again when another task had its turn (`rseq`) and all of
  `membarrier`. Programs can shut themselves in, with Linux's calls for that (Landlock): they say which files and
  which ports of TCP they will still need, and whoever takes them over gets to no others. Test programs print
  the same as on Linux 6.8.
- Repaired in the kernel: with `O_ASYNC` a program could get a signal for a TCP connection to which nothing new
  had come. A computer whose cable is plugged in tells switches of its IPv6 address before it asks about it.
- G49. The kernel for 64-bit ARM has the USB drivers of x86-64. The handheld RG35XXSP plays games from a USB
  stick at its USB-C socket, and a keyboard works as its buttons, with both of its systems: tried in the
  emulated handheld only. Mixing pictures against flicker takes 4.1 ms of work in place of 5.2, in the
  emulated handheld too. Its log says what games, menus and sleep use of the battery.
- T38. Scripts in the web browser reach into frames of their own site: `contentDocument`, `parent.save()`,
  `frames[0].Array`, an empty frame that a script writes into. Each page keeps a process of its own, and
  one of another site stays out of reach ([ADR 63](docs/adr/0063-scripts-reach-into-frames.md)). A step
  into another page costs about 0.1 ms.
- T40. In the web browser people can write on pages that can be written on (`contenteditable`): text,
  paragraphs, lists, bold and the like, with keys, mouse, input methods and `document.execCommand()`, and
  taken back with Ctrl+Z. CKEditor 4 and TinyMCE 5 and 7 work. What is copied loses its look.
- T39. A web page can no longer use up the memory of the computer. One that wants more than its share is
  ended, and the window says so; when memory runs out all the same, pages are ended before programs of the
  user. Files and answers that become very large when they are unpacked are refused, or written to the disk
  piece by piece. What waits for all pages of a window together has a limit too. On Linux and OMG OS; on
  Windows and macOS only scripts have a limit.
- T41, first part. Pages need about half the memory: the HTML standard in one piece takes 2.1 GB, before 4.3;
  a long page of Wikipedia 220 MB, before 300. Large arrays of bytes in scripts are filled and copied as
  fast as bytes can be.
- L53. The browser's JavaScript writes and reads numbers with all their digits, reads dates in all the forms
  that Chrome reads, keeps frozen and sealed objects as they are, sorts as Chrome does when the comparison
  only says true or false, has `Math.asinh`, `acosh` and `atanh`, and runs `for await` in the same order as
  other engines. Scripts that watch objects or functions through a proxy work as in Chrome. About fifty
  mistakes, found by running random scripts beside Node. `history.go(-3)` of a page goes back three places; it
  went back one.
- The manual can be read and searched on the website, and the standard library works in its playground. `omg
  web/pages.omg SITE` makes the pages from `docs/`: the guide and a page for each module of the library too,
  with examples that run in the page. Programs there can ask their reader for a line.
- An archive or an answer from the network that was cut off on the way is always reported as damaged.
- Keys for encrypted mail that OMG makes can always be used in GnuPG.
- T42. Tests: a change to the language alone is tested on every system with the suites for the language, and with the
  programs on Linux, before it is merged; the rest follows right after it
  ([ADR 94](docs/adr/0094-the-language-is-tested-first.md)). A suite that stands still for 15 minutes is ended and
  named. `scripts/try.sh` tries a branch on Windows (also on ARM), Linux on ARM and Macs before there is a pull request.
- L77. **Texts inside lists, dicts and objects are shown in quotes**, `["a", 1]`, and an empty one can be seen
  ([ADR 103](docs/adr/0103-texts-in-lists-are-in-quotes.md)).
- L78. **An object made with a wrong number of values**, `Dog(1, 2)`, is a SyntaxError before the program runs, when it is
  clear which class it is (ADR 107).
- **A source file that is not UTF-8 is a SyntaxError** with its line. Its texts had broken letters. Files with a byte order
  mark or with line ends of Windows are read everywhere.
- **`"text" |> raise()` in an `except` raises that text.** It raised the error of the `except`.
- L76. **`omg --fmt` writes the one style of OMG**: spaces, blank lines, long lists and all else, not only the indentation
  ([ADR 104](docs/adr/0104-one-way-to-write-a-program.md)). Most files change a little the first time, and for a file
  with a syntax error the command ends with 1.
- `omg --check` tells when a proc that promises a result can end without a `return`. It took `v.y ?? "x"` for a mistake
  where only some objects have a field `y`.
- Hints for `if x return y`, loops as in C, a block in one line, and for what a module of the library does not have.
- A range with more numbers than there is memory for, `alloc xs := 0..n`, is a SystemError.Limit that can be caught. It
  took all memory of the computer. A long range that is kept as a list takes about twice as long to make as before.
- A program that is nested too deeply for the compiler is told with its file and line. Many `? :` behind each other become
  JavaScript in a moment: 4,000 took 124 s and take 0.26 s.
- `omg --build prog.omg prog.omg` and its like went over their own source and refuse now. A file that is a link stays one,
  and what it leads to is written.
- A field with a type of an object whose class was changed, and a class that stands before the import of its parent, were not
  always tested.

## 0.3.1 (2026-12-30)

**Everybody who has 0.2.0 or 0.3.0 should take this version.** It repairs a fault in how data is
checked, in all of the ways in which OMG runs a program. A program that was built with an older version
has the fault inside: build it again with this one.

It matters to programs that read JSON, or anything else that becomes a dict, from others and ask `is`: in 0.2.0 and
0.3.0 a dict could be taken for an object of a class, also by a parameter with that class for its type, and whoever
sent it chose its fields. It could not run code, add methods or damage memory. `value_to_bytes` / `bytes_to_value` with
a list of classes were not touched, nor programs that never ask `is` about data from outside.

For the language nothing else is new, but that very long programs can be built for 64-bit ARM. OMG OS and its programs in
this version have everything that is named below, and more repairs of their security (K65).
What it was tried on, and where to begin, is as [for 0.3.0](CHANGELOG.md#030-2026-12-29).

- G60. A mail program: `omg-mail` with a window and `mail` for the terminal. It reads and
  sends over IMAP and SMTP, always encrypted, works without a connection and catches up later,
  finds the servers of an address, shows threads, and answers invitations. A mail that is
  designed as a page is drawn by a process without rights, and its pictures from elsewhere are not
  fetched ([guide](tools/mail/README.md), [ADR 62](docs/adr/0062-mails-are-read-from-the-disk.md)).
  Tried with made-up servers, Dovecot and Postfix, never with an account of a real provider. Outlook.com
  lets nobody in without OAuth 2, which is not there.
  - `omg-keys` keeps passwords for programs in an encrypted file, which opens with the login
    ([ADR 61](docs/adr/0061-passwords-that-programs-keep.md)).
- G65, first part. Mail finds words in the texts of the mails that are on this computer
  without asking the server; several words may stand anywhere in a mail, and quotation marks
  keep them together (`mail -w WORDS` in the terminal). An account can have several addresses,
  and an answer goes out from the one that the mail was written to. Rules put new mails into
  folders, mark them as read or give them a star.
- G65. Mail signs, encrypts, opens and checks mails, with certificates (S/MIME) and with keys of
  OpenPGP, in the window and in the terminal (`mail -E`, `-S`, `-P`). It makes a key or takes one
  from a file, sends it along, keeps the keys that come with mails, and says when a different one
  comes from an address. Above a mail stands who has signed it, or what is wrong; what was changed
  on the way is not shown. Drafts and mails that wait lie encrypted on the disk
  ([ADR 67](docs/adr/0067-signed-and-encrypted-mails.md)). Compared in both directions with GnuPG and
  openssl; nobody outside of the project has checked the encryption.
  - `tools/pgp` reads and writes keys and messages of OpenPGP (RFC 9580 and 4880),
    `tools/lib/envelope.omg` encrypted envelopes for certificates (CMS).
- T24. The web browser shows pages inside of pages (`<iframe>`, `<frameset>`), as logins, payments,
  films and maps need them. Each has a process of its own without rights, so the page around cannot
  see what is typed into the one inside, nor the other way. Scripts of both talk with
  `postMessage()`; `sandbox`, `frame-ancestors`, `X-Frame-Options` and `SameSite` are kept, and
  storage in a page of another site is kept apart. A frame costs about 5 ms and 6 MB
  ([ADR 53](docs/adr/0053-a-page-in-a-frame-is-a-page-of-its-own.md)). Scripts cannot reach into frames of their
  own site yet (T38), and no real payment has been tried.
- T36. Web pages can draw: `<canvas>` with its 2D context, `Path2D`, `ImageData`, `ImageBitmap`,
  `OffscreenCanvas` and `DOMMatrix`. Of 275 drawings made up at random about 0.2% of the pixels
  look different from Chromium's. No WebGL and no filters.
- K40. Files on disks of Linux with ext4, ext3 and ext2 can be changed as well, also on volumes of LVM:
  owners, permissions and links stay, and the disk's own journal keeps it in order when the power
  fails ([ADR 52](docs/adr/0052-writing-to-disks-of-linux.md)). `e2fsck` and Linux find nothing wrong; no disk that
  somebody works with has been tried.
- K40. Disks with btrfs show what programs had saved right before a crash, and can be on several
  disks (RAID0, 1, 10, 5, 6), also with as many missing as RAID allows. `omg-mount` finds the others by
  itself, but never puts a stick together with a disk of the computer; `--with` names them. 128
  disks after a crash and 28 sets of several had the same files as with Linux.
- G61. PDF documents: pages can be turned, moved, removed, added from other documents, and saved as a
  document of their own, in the list at the side and in the menu Pages. The file is written anew then,
  so that a page that was removed is really gone ([ADR 60](docs/adr/0060-pages-of-documents.md)).
  - `pdfunite` and `pdfseparate`, as in Poppler.
  - Signing: what an author locks with a signature stays locked and is said before; a service that the user
    names can confirm the time. It gets a checksum and nothing else.
  - Repaired: "Save a copy" copied whatever stood in the file, also when another program had written only half of it.
- K58. `fsck` checks the disk that OMG OS runs from while others go on writing to it, and
  repairs it without a restart; also other disks of OMG OS, encrypted ones (it asks for the
  password) and images. It says in plain words what is damaged and which files that concerns, and
  asks before it changes anything ([guide](tools/os/check/README.md),
  [ADR 59](docs/adr/0059-checking-a-disk-in-use.md)). `mount -o remount,ro` and `remount,rw` are there.
  Tried on about 8,000 disks damaged at random and in four machines; no disk that broke by itself has
  been tried.
- K48. The processor sleeps deeply while it has nothing to do (MWAIT, with the depths that the firmware's
  tables name) and chooses its speed itself, saving more on the battery. `omg-power processor`
  shows it, `omg-power compare` measures whether it helps, `idle` and `speed` in `/etc/power.toml` change it. A
  computer that does not come back twice in a row sleeps only lightly from then on
  ([ADR 58](docs/adr/0058-how-deeply-a-processor-sleeps.md)). The report of a stick says each minute what
  the processor and the battery did. Tried with an imitated processor only.
- K48. The brightness of the screen can be changed, with the keys of a notebook, the sun in the
  bar or `omg-power light`, on Intel's graphics and on older notebooks whose tables do it. The light
  goes off while the computer sleeps, with the lid closed, and a minute after the screen was
  locked ([guide](tools/power/README.md#the-light-of-the-screen)). No real screen has done it yet.
- G54. Films in VP9 with 10 and 12 bits play, and what only the film's file (MKV, MP4) says about
  HDR counts. VP9 is decoded on several processors: on four of them a picture of 1920x1080 takes 12
  to 14 ms in place of 21 to 32, and one of 3840x2160 36 to 49 in place of 76 to 80. Films larger
  than HD catch up when they are late.
  - Repaired: in VP9 a rare wrong picture after a small change of size, and 4 MB of memory that were
    kept after each jump in a film of 1920x1080.
- G54. All of HE-AAC can be played, high tones and the stereo of version 2: 71 files of the standard,
  12 of Fraunhofer's encoder and 1,000 made at random as from ffmpeg and Fraunhofer's decoder. Like
  H.265 it is in no build by default
  ([ADR 69](docs/adr/0069-the-high-tones-of-he-aac-are-left-out-of-builds.md)): the players start
  `omg-sound-heaac` if somebody has built it.
  - Repaired: a damaged AAC packet could give another error each time.
- K52. Locks can lend priority: when an urgent program waits for a lock, the one that has it runs as
  urgently until it gives it back (`PTHREAD_PRIO_INHERIT`, robust ones as well). Programs can wait for
  up to 128 locks at once (`futex_waitv`), and the newest calls of that kind (`futex_wait`,
  `futex_wake`, `futex_requeue`) are there. Wine and newer versions of glibc ask for these.
  - The kernel says which code gives a page of memory back twice, instead of handing it to two programs.
- K65. The attack on OMG OS by agents of this project is finished
  ([note](docs/engineering/2026-12-29-attack-on-omg-os.md)). The 20 repairs that mattered most are in
  0.3.0. These are the others, about 40, each with a test. It is no review from outside (K29).
  - Network: strangers can no longer find out what other connections do, from which port a name is
    asked for, or how much the computer sends. Name servers and routers that are gone make room for
    those that are there, a connection goes on when a router says that packets must be shorter, and a
    computer that wakes without an address gets one.
  - SSH server: a few silent callers do not keep others out, the time of an answer does not say who
    exists, and a list of keys behind a link is judged where it lies.
  - TLS: nothing that comes in the clear counts after the keys are there, and a server that sends
    nothing for ever is given up, so `curl -m` ends in time.
  - Wi-Fi: made-up networks do not hide the real one, and a new key for everybody begins at the right
    number.
  - Browser, archives, films, documents, editor: files and answers that need very much time or memory
    are given up early. On Windows the file manager asks before it opens a link or an installer.
  - Folders of other computers and phones go on after an answer that makes no sense.
  - Services: a time zone in somebody's settings is a name and never a file, one user cannot take all
    places at the services for power, Wi-Fi and planned tasks, and the folder of the window servers'
    sockets is always root's.
  - An acknowledgement of TCP costs the kernel little, however much is on its way.
- D3. Webcams on USB: a driver, the command `camera`, and a window "Camera" with a preview, photos,
  a timer and the camera's settings ([guide](tools/camera/README.md)). Programs can use isochronous
  transfers of USB devices for it. The drawing library writes JPEG files.
- D3. Programs can record: from a microphone that is built in or plugged into a socket (HD Audio), and
  from one on USB. The sound server records for several programs at a time, only for who sits at the
  computer, and PulseAudio's `parecord` works. New: the command `record`, `volume mics`, `volume mic`,
  and microphones on the page Sound of the settings, with a bar to try them.
- D3. The desktop's bar shows a sign while a program records or uses a camera, and a recording can be
  ended there. It does not say which program has the camera.
- D3. The loudspeakers are silent while headphones are plugged in (`sound=all` on the kernel's command
  line switches that off).
- D3. USB disks that know UASP get up to three commands at a time, and go on the older way when that
  gets into trouble. In QEMU, reading 1 MiB takes 12.7 ms instead of 14.4 the older way and 18 before.
  Starting from a stick with a BIOS takes 139 commands to read instead of 2,938.
- D3. Sound, microphones and webcams also work on USB controllers from before xHCI (EHCI, OHCI, UHCI).
  All of this was tried with QEMU's and imitated devices only, never with a real one.
- L57. A language server written in OMG, `omg-lsp` ([guide](tools/lsp/README.md)): any editor
  that speaks the Language Server Protocol shows mistakes while one types, completes, explains,
  finds, renames, lays out and colours, without Node. `omg-fmt` lays out as `omg --fmt` does.
- T28. In the web browser each page runs in a process of its own that has no
  rights: it cannot open a file, reach the network or start a program, and the
  cookies of other sites are not in it. So a mistake in the reader of a script, a
  picture or a font is no longer enough to take these. The part with the window, the
  cookies and the files checks all that a page's process says. This holds on Linux
  and OMG OS, and on macOS; on Windows a page has a process of its own that keeps the
  user's rights. A page that breaks says so and can be loaded again. To come up takes
  about 15 ms more than before ([ADR 49](docs/adr/0049-pages-without-rights.md)).
- K50. What reads the frames of strangers in `omg-wifi` is a program of its own. It
  runs as the user `wifi` and has given up all rights
  ([ADR 50](docs/adr/0050-what-strangers-send-has-no-rights.md)).
- K50. Intel's wireless cards sleep between beacons while the computer runs on its
  battery; `omg-wifi saving battery|always|never` changes that. Tried with an imitated card
  only, which gets the same orders from Linux's driver.
- K50. Intel's Wi-Fi cards do 802.11ac, with up to 433 Mbit/s in the air in place of 150,
  where the access point and the country allow four channels at once. When nothing gets
  through that way, the next try is without it. So far only with an imitated card.
- K50. Intel's Wi-Fi cards encrypt and open the frames themselves. The processor needs 1 to 3 µs for
  a frame of 1,400 bytes in place of 33 to 52 (one core of a server at 2.3 GHz), and with WPA3 many
  frames go out at a time, too. When a card does it wrong, the program does it as before. Tried with
  an imitated card only.
- K40. Files on disks of Windows (NTFS, also inside of BitLocker) can be changed:
  "Allow changes..." in Files, or `omg-mount --write`
  ([ADR 48](docs/adr/0048-writing-to-disks-of-windows.md)). `chkdsk` finds nothing wrong
  with disks that were changed at random, but no disk that somebody works with has
  been tried. Disks with XFS can be read.
- G59. Films of 3840x2160 with 24 pictures a second are shown whole, on four processors; it
  was two of three pictures. Large pictures of windows are copied less often
  ([measured](docs/engineering/2026-12-29-pictures-to-the-screen.md)).
- G55. Pages, downloads, the caret and the handheld's programs no longer stand still or
  hurry when the computer's clock is set, by a person or by the network.
- I13. Programs have their pictures in Software before they are installed: a source
  carries them, and its signature vouches for them.
- G51. PDF documents: mark text, write notes and draw on the pages; forms work out the
  usual sums and show numbers and dates as their author wants, without running a
  script; sign with a signature of your own or a `.p12` file, and see who has signed,
  whether it is right and what was changed after it
  ([ADR 51](docs/adr/0051-signatures-in-documents.md)).
  - Repaired: some documents locked with AES-256 were taken for ones without a password.
- G50. `git` signs commits and tags and checks signatures, with `gpg` or
  `ssh-keygen -Y`, which signs and checks files too. `git daemon` and `git shell`: a git
  of another computer clones from OMG OS over SSH and pushes to it. What is pushed waits
  apart until the hooks have accepted it, and leaves nothing behind if they refuse it.
  - Repaired: settings of `git -c` reach hooks, helpers and submodules; what those print
    no longer overwrites a log; in the folder of somebody else's repository only the
    commands that need it refuse.
- Printing and scanning believe a certificate that nobody signed for one question only.
- G53. When a server asks for a name and a password, or a page for files, the web
  browser shows the same dialogs as all other programs: in the user's language and
  theme, from right to left where that is right, and read aloud. Errors of secure
  connections are in the user's language too. After following a link the screen reader
  says the name of the new page; it said only "page".
- G54. The film player has chapters, and shows subtitles that are pictures (as on DVDs
  and Blu-ray discs), in the film or beside it. The picture viewer, the file manager and
  printing read AVIF photos. Repaired in AV1: some films with pictures out of order took
  the wrong one for an earlier one, and in rare films of 12 bits white samples became black.
- K52. Programs of this year's Linux systems (glibc 2.42 and later, as in Ubuntu 26.04)
  see a terminal on OMG OS: before, their shells had no prompt and no editing. Ctrl+S,
  Ctrl+Q, Ctrl+V and Ctrl+R work. New calls: `splice`, `tee`, `vmsplice`, sealed memory
  files, `execveat`, `pidfd_getfd`, `kcmp`, `unshare`, `syslog`, `reboot`,
  `process_madvise` and others.
- In the installer a password for the disk that was typed before another keyboard was
  chosen could be another one than the person thought (`"` and `@` change places between
  the US and the UK keyboard). The choice stands before the password now, is for the
  desktop as well, and forgets what was typed before. So does the login screen when a new
  person chooses another keyboard after the password.
- K52. Programs of Linux find out what they have used: `getrusage` and `/proc/N/io` have
  real numbers, and some sixty files of `/proc` and `/sys` are new. Files can have holes
  (`fallocate`, `SEEK_HOLE`).
- K51. stress-ng runs beside Linux, and what it found is repaired:
  - A program that the kernel had to end left its timer behind, which could stop the
    computer.
  - Whoever is woken while all cores compute has its turn after 1 ms, not after 10.
  - The filesystem goes on after a disk that could not be read for a moment.
- The handheld sleeps with its lid closed, and after ten minutes without a button: screen,
  sound and light are off, and the processor runs at 480 MHz. It goes on where it was in half
  a second (measured in the emulated handheld). After four hours, or a tenth of the battery,
  it switches itself off, with the place in the game kept. The page SYSTEM chooses which of
  the two systems on the card starts.
- G49. On 64-bit ARM gdb, strace, seccomp filters and core files work as on Linux. Small system calls
  that copy take about 30% fewer instructions there (647 in place of 921, counted in QEMU).
  - Repaired, not only there: `/proc/N/maps` left out the zeros of a program (`.bss`) behind what its
    file has, so core files written by gdb were not complete.
- T37. The tests on GitHub run on more machines at once, each with a share of the suites, and
  the same files are not tested again after a merge
  ([ADR 57](docs/adr/0057-files-are-tested-once.md)). A pull request took 27 minutes and now takes
  about 17, when macOS has machines free.
- Repaired, found by checks that failed now and then:
  - The browser left 3 MB of shared memory behind when it ended while a page did not do what
    pages do. macOS has 4 MB for all programs, so after two of these nobody got any.
  - Films stood still when there was shared memory for some of their pictures only, as on macOS.
  - Two quick clicks with the right button on the desktop left two menus.
  - OMG OS: `/proc`, `/sys`, `/dev` and `/dev/pts` have device numbers of their own, so that
    `find -xdev` and others can tell them apart. Letting go of a stick waits a moment for programs
    that only look at it.

## 0.3.0 (2026-12-29)

**If you use OMG OS 0.2.0, take this version.** The older one can damage the file
system on its disk while it starts. That is rare, and most of the time nothing says so
([what happens, and to whom](docs/handoff/disks-and-devices.md#a-damaged-tree-at-startup)).
A disk that has it already is not mended by this version, so keep a copy of what you need.
On a computer where OMG OS is installed, "Repair the system on it" from
[a stick](tools/os/stick/README.md) puts this version beside the old one and leaves what is in
`/home` and `/etc`. For a virtual machine, take the new image and bring your files over.

**What it was tried on.** The language: Linux on x86-64 and ARM, Windows and macOS on
Apple's processors, on GitHub's machines. OMG OS: virtual machines (QEMU, and a part of it
in VirtualBox), one handheld, the Anbernic RG35XXSP, and since this version
[one laptop](docs/handoff/disks-and-devices.md#the-first-laptop), an Asus X1500E, on whose disk
it is installed, with its touchpad and its Wi-Fi. No other PC has started it that we know of.
No real printer, scanner, headset, camera or Braille display was ever used with it, no native
speaker has read its translations, and nobody outside the project has reviewed its security or
its cryptography. So do not put it on a computer whose data you need, and do not log in with
its browser where a stolen password would hurt. [STATUS.md](STATUS.md) says for each part how
well it works and what that rests on.

**Where to begin.** The language: unpack the archive for your system and run
`bin/omg examples/hello_world.omg`. OMG OS: `omg-os-0.3.0.zip` has the whole system on one disk
image, and scripts that start it in QEMU and VirtualBox. `omg-os-kernel-0.3.0.zip` has the kernel
and its console alone. A stick for a real PC is built from the source
([how](tools/os/stick/README.md)).

### Repaired

- K54. OMGFS no longer damages its tree while OMG OS starts. `/dev/shm` was
  made without the filesystem's lock while the firewall looked for its rules,
  and once in a great while an item of one got into the tree of the other. The
  kernel now reports any use of a filesystem without its lock, and does not
  write a tree that is wrong in memory. A search looks at each key against all
  blocks above it, and cleaning up after a restart keeps its work on the disk
  when it cannot read the tree.
- K65. A thread of the project tried to break in, and what it found first is repaired here. Most
  of it was so in 0.2.0 too. Nobody outside the project has looked yet.
  - The browser, `curl`, `wget` and `omg-pkg` believe nothing that a proxy says in the name
    of an HTTPS server.
  - The browser shows the address of the page that is on the screen, also while that page leads
    somewhere else, and a script cannot put a name or a password into it.
  - `git` agrees with itself about the host in an address, so a password goes to no other one.
  - A Wi-Fi network that was joined with WPA3 is not joined with less, and one with a password
    not without it, also when somebody chooses it in the list. Whoever has made their network
    weaker forgets it first. Two kinds of frames that could end the Wi-Fi service no longer do.
  - `sshd`: passwords longer than 1,024 bytes are refused at once; `ForceCommand` goes before
    the command of a key; all lines with `DenyUsers` and its like count, also in Settings, and a
    name that could keep nobody out is refused; `from=` knows networks, and what makes no sense there keeps
    out; what a stranger says cannot look like a line of the log; it listens for others at
    addresses only.
  - `ssh` refuses names of computers and users with signs of a shell in them.
  - A password for a scanner that nobody could read is not sent so that everybody can.
  - A JPEG with a second head takes no more memory than its first one says, and a login question
    without its last quote no longer ends the browser. In archives, a link cannot take the place of a folder whose name
    differs only in capitals, on disks that take both for the same.
  - The kernel: the limit for lists of `epoll` in each other counts in both directions, as on Linux, and
    a message has no more in it than what the program gave. Before, a program without rights could
    stop the computer, or see old memory of the kernel.
  - These are the repairs that matter most. What else was found comes with the next version.
- K62. Several programs that write much to one terminal at the same time, as
  `make -j` does, could stop the computer after 20 seconds. It has been like that in
  every version before.
- K50. Heavy traffic in both directions no longer stops Wi-Fi until its service is
  started again; that was so in 0.2.0 too. Leaving a network right after choosing it
  no longer ends the service, and an access point that claims a channel that does not
  exist is ignored.
- `sshd` gives a terminal its settings before the program in it starts. A program
  that asks for a password could be faster on a busy computer, and what was typed
  was then shown.
- Of two `ssh` that called a new server at the same moment, one could refuse to go on and
  say that the server had another key than before.
- On Windows, the browser could read an older value of a cookie, or of something else that
  pages keep, while another of its windows was removing a file of that store.
- The screen reader says what a program adds to a line in a terminal once, whenever it
  looks. It could read all of the line again.
- I12. The installer carries the keyboard that was chosen over to the first
  start. The menu of two systems says when each was made and which one starts
  by itself. Repairing a disk puts it on the firmware's start list again.
- K57. OMG OS did not get to its desktop on the first laptop it was tried on (Asus
  X1500E, Core i5-1135G7). Five mistakes are repaired:
  - The desktop crashed again and again where the graphics card has its
    memory above 4 GiB.
  - Where the old 8254 timer runs far too slowly, the kernel took the
    processor for 15 times as fast as it is, and everything took 15
    times as long. The timer of ACPI, the processor and the clock of the
    day now outvote it.
  - The second core stayed off because its clock differed from the first
    one's. Where that comes from what the firmware has set, all cores now
    get the setting of the first one.
  - A core that stays off made a system on a stick start again after a
    minute. Now it only stays off.
  - On a computer whose clock was years slow, the login gave up on the
    window server at once when the clock was set. It now waits by a
    clock that nobody sets.
- G55. When the clock is set, as at the start of a computer whose own clock
  is wrong, programs wait no longer and no shorter for that: messages stay
  for as long as they should, a program that is asked to end has its time,
  sound and films go on, and the web server does not close its connections.
  Only the desktop's windows and its lock did so before.
  `notify-send -t MS` says how long a message stays.
- The screen no longer locks at once when the clock is set forward. The
  window server took the jump for hours without a key pressed. It now
  measures time with a clock that nobody sets, and so do the timers of all
  windows, which stood still when the clock was set back, the restart of
  the program that unlocks the screen, and the wait for windows to close
  when somebody logs out.
- A Wi-Fi network that hides its name could be joined once and was not
  found again, when the answer to the question for its name was the last
  thing the computer had heard of it.
- Num Lock is on when the desktop starts, so the number pad writes digits.
  It was off, and in a field for a password nobody saw that. Where the
  number pad moves the pointer it still starts off.
- K55. A socket timeout on OMG OS could end early when several timer
  interrupts were late. The kernel now checks the same monotonic clock
  programs use before ending the wait.
- K56. The crash service was getting root's user and group numbers
  even for an ordinary program. It now gets the program's own numbers.
  Reports reserved for root stay private.
- A list that folds out where it has no room beside its field lies under
  the pointer at once. A click that took longer than a quarter of a second
  then chose whatever was there. Now only a pull or the next click chooses
  something. A panel with such a list in it stays open.
- OMG OS: the computer goes to sleep also when a program has an alarm that
  rings all the time. Before, that could be refused after five seconds.
- Unplugging a camera or phone on OMG OS could leave an empty folder in
  `/net` when the kernel closed it just before `omg-folder` did. The
  watcher now checks again and removes the empty directory.
- The file manager: a disk that is chosen with the arrow keys stays chosen
  when something is plugged in, and two seconds after the start. On Windows,
  closing a window whose helper is just ending is no error any more.
- A shell that asked for its size as soon as it started could see zero
  rows and zero columns. Terminal and `admin` now set the size before
  the program starts.
- The file manager and Disk space leave no finished program behind in the
  list of processes after a copy, a search or a count.
- On Windows, `run-vbox.ps1` leaves a VirtualBox machine with the chosen
  name alone. Start it again in VirtualBox Manager or use `-VmName` to
  give a new machine a different name. Headless tests pick a fresh name.

### New in OMG OS

- OMG OS is installed on [the first real PC](docs/handoff/disks-and-devices.md#the-first-laptop),
  a laptop, with its touchpad and its Wi-Fi.
- G31. Windows are several times as fast on large screens. A window of
  3840x2160 whose picture changes as a whole shows 50 pictures a second in
  place of 7, one of 1920x1080 570 in place of 41. A film in HD with 24 or 30
  pictures a second now shows all of them on a screen of 3840x2160; it was
  ten a second ([measured](docs/engineering/2026-12-29-pictures-to-the-screen.md)).
  Pictures are kept as the screen has them, large ones lie in memory that the
  program and the window server share (MIT-SHM), and a film's pictures are
  enlarged on several processors.
- G54. OMG Films plays AV1 on several processors, two and a half to three times
  as fast on four, and leaves out pictures that no other one needs when it falls
  behind.
- G52. "Planned tasks" is a window for reminders and commands at set times. It shows
  what `crontab` and `at` have planned too, and how the last time went. The file
  manager shows at once what other programs change in a folder, also a file that
  grows. Counting in Disk space and the last step of an archive no longer hold up
  their windows. `sort`, `tee`, `dd`, `split` and everything that goes to a file with
  `>` say it when a disk turns out to be full only as the file is closed. An idle
  terminal wakes 2 to 3 times a second in place of 127.
- I11. Programs for everybody: `omg-pkg install --everybody` and a button in
  Software ([ADR 46](docs/adr/0046-programs-for-everybody.md)). Root checks what
  a person has fetched, and a user that nobody is builds it. `omg-pkg` does not
  follow a source from https to http any more: a source that gives its own key
  could be led away to one with another key.
- G48. The settings have pages for what belongs to the computer: the servers
  that set its clock, the firewall, remote login with SSH, and its name. A
  computer can be renamed without a restart (`sethostname`).
- G44. Scanners that want a password (Digest, or Basic with a warning when others
  could hear it) or speak TLS can be used, and "Print…" copies from the scanner to a
  printer. Printers and scanners sign their certificates themselves: the first one is
  written down, and another one later is refused until somebody says that it is right.
  Printers with `ipps://` work that way too.
- D2. OMG OS has a driver for the touchpads of newer notebooks, which are
  on I2C: moving, tapping, dragging, clicking, and scrolling with two
  fingers. It was tested with controllers and touchpads that programs
  imitate, one of which Linux's own drivers take for a touchpad of ELAN.
  A real one, the ELAN1200 of an Asus X1500E, moves, clicks, drags and
  scrolls. The command `omg-touchpad` says which ones there are. Root can
  move the mouse from a program by writing to `/dev/input/event1`.
- D2. Two fingers on a touchpad also scroll to the sides, and so does a wheel
  with Shift. The settings have a page for the touchpad: tapping, direction,
  speed, and whether it is ignored while somebody types, for each user.
- D3. Disks behind Intel's VMD are found; RAID volumes are left alone. Devices
  behind hubs of USB 3 work at USB 3's speed. Both were tried with imitated ones
  only.
- K27. OMG OS has a driver for the wireless cards Intel Wireless-AC 9461,
  9462 and 9560 inside of notebooks with an 11th-generation Intel
  processor, on 2.4 and 5 GHz. It was tested with a card that a program
  imitates and compared with Linux's driver on the same card. A real 9461
  has joined the hotspot of a phone and the network of a building. Root
  can drive other PCI devices from a program too, by `/dev/bus/pci`.
- K50. Intel's Wi-Fi cards do 802.11n, with up to 150 Mbit/s in the air in place of
  54, and keep to the limits for the transmitter that the maker of the computer has
  set. Both were tried with an imitated card only. `omg-wifi` says how fast it sends
  and hears.
- K30. Started from a BIOS, OMG OS has the size that the screen says it has, as it
  does from UEFI. It was always 1024x768. When the graphics card cannot show that size
  it is the largest one of the same shape, and the desktop knows how large the screen
  is in millimetres, for the size of its letters.
- G53. The question for the password of an encrypted disk, the faults of the
  installer, what printers and scanners report, the Game Boy app, First try, the
  notice about full memory and the faults of Wi-Fi are shown in the user's language,
  one of 18 besides English. So are all guides and the pages of all programs in the
  help. Nobody who speaks them every day has read the texts.
- Beside the password of a Wi-Fi network stands which keyboard is in use,
  and another one can be chosen there. The page Network of the settings
  shows the MAC address of the adapter. The log says of each try to join
  how far it got, without the name of the network.
- G46. When a program crashes, the desktop offers to open its report
  in Logs. The message names the program. Only the owner sees the
  offer, and the details stay in the report.
- OMG OS: the file that MediaTek's chip for Wi-Fi needs comes with the system,
  unchanged and with [its licence](tools/wifi/firmware/README.md), so nobody has
  to look for it. Still nobody has tried a real adapter.
- The licence of AV1's patents lies
  [beside the decoder](tools/video/AV1-PATENTS.txt) and is on the disk of OMG OS.
- The desktop offers Sleep beside Switch off. It keeps windows open and
  locks the screen for people with a password. The bar hears of changes
  to the battery and cable from the power service.

### The language

- L44. Programs can catch `ValueError` for malformed JSON, CSV, regular
  expressions, hex and Base64, `TypeError` for unsupported types, and
  `IndexError` for a read or write outside a byte buffer. Handlers that
  caught only `RuntimeError` for those cases need to change. The tools
  and the formatter now keep the original error when passing it on after
  cleanup.
- L48. A program can give up its rights: after `process_confine()` it uses what it
  has open, and nothing else ([ADR 45](docs/adr/0045-a-program-gives-up-its-rights.md)).
  Not on Windows.
- L47. `shared_make(n)`, `shared_open(number)` and `shared_remove(number)`: memory for
  programs that were started apart. Not on Windows, not in JavaScript.
- L49. `Bytes` is a type for byte lists. A loop over the pixels of a picture took
  18 ms in place of 34 with it.
- L50. Shared bytes in a circle of objects are let go of. 200 rounds with 33 MB each
  left 6.6 GB.
- L45. On macOS, `omg --profile` could end the program if it interrupted
  a library call. The profiler now counts that time without trying to
  read OMG's stack inside the library.
- JavaScript: a proc with some hundreds of tests of one name can be read by
  browsers with a small stack. The playground stopped with "Maximum call stack
  size exceeded" in Chrome on Windows.

## 0.2.0 (2026-12-26)

The first version of OMG that is published: a small language made for fun
and for learning, with a compiler that is written in it, and OMG OS, a
desktop operating system made of programs in that language.

**What it was tried on.** The language: Linux on x86-64 and ARM, Windows and
macOS on Apple's processors, on GitHub's machines. OMG OS: virtual machines
(QEMU, and a part of it in VirtualBox), and one handheld, the Anbernic
RG35XXSP. **Nobody has started OMG OS on a real PC yet.** No real printer,
network card, headset, camera or Braille display was ever used with it, no
native speaker has read its translations, and nobody outside the project has
reviewed its security or its cryptography. So do not put it on a computer
whose data you need, and do not log in with its browser where a stolen
password would hurt. [STATUS.md](STATUS.md) says for each part how well it
works and what that rests on.

**Where to begin.** The language: unpack the archive for your system and run
`bin/omg examples/hello_world.omg`. OMG OS: `omg-os-0.2.0.zip` has the whole system
on one disk image, and scripts that start it in QEMU and VirtualBox. The first
start asks who will use it. `omg-os-kernel-0.2.0.zip` has the kernel and its
console alone. To make a stick for a try on a real PC, build it from the source
([how](tools/os/stick/README.md)).

### Added: the language

- Errors have kinds: `except err: KeyError | IndexError`, kinds of one's own
  with `raise("ConfigError", text)`, and `raise()` to pass one on with its
  traceback ([ADR 42](docs/adr/0042-errors-have-kinds.md), #181).
- [`std/time`](docs/03-language-tour.md): dates, durations and the time
  zones of the world (#181).
- [Packages](docs/13-packages.md): `omg-pkg` fetches them from signed sources
  that anybody can run, with versions and a lock file, and installs programs
  ([ADR 11](docs/adr/0011-packages.md), #162).
- `omg --build --debug` for Windows, for gdb. Executables for Linux have the
  names of their procs in them, for gdb, perf and crash reports (#178, #181).
- `bin/omg` and `bin/omg.exe` can be compared with their source byte for byte,
  by `scripts/check-bin.sh`, and what `--build` writes is the same in every
  folder ([ADR 39](docs/adr/0039-binaries-anybody-can-check.md), #178).
- Types in the standard library: `omg --check` finds wrong calls of it (#178).

### Added: OMG OS

- **The desktop in 18 languages besides English**, with windows in the mirror
  for Arabic and Hebrew, and dates, numbers and sorting as each writes them
  ([guide](tools/lang/README.md)). Input methods for Chinese, Japanese,
  Korean, Vietnamese, Amharic and Tamil ([guide](tools/typing/README.md)),
  and 109 keyboards (#162).
- **For people who do not see the screen or use no mouse**: a screen reader
  with a voice of its own in 19 languages, Braille displays on USB, high
  contrast, a magnifier, and everything by key, from the login screen on
  ([guide](tools/desktop/reader/README.md), #162).
- [Try it from a stick](tools/os/stick/README.md): OMG OS on a PC without
  touching its disks, with a report of what works (#181).
- [Beside Windows or Linux](tools/os/firmware/README.md) on one disk, and the
  disks of both can be read: NTFS, BitLocker, ext4, btrfs, LUKS, LVM
  ([guide](tools/os/foreign/README.md)).
- [Backups](tools/backup/README.md) onto a stick, by themselves, as files that
  any computer can read. [Sticks](tools/os/sticks/README.md) are opened,
  ejected, erased and encrypted from the desktop. exFAT.
- [Wi-Fi](tools/wifi/README.md) with WPA2 and WPA3, for one kind of USB adapter
  so far, whose maker's file the user hands in (#181).
- [`ssh`, `scp`, `sftp`, `ssh-keygen` and `sshd`](tools/ssh/README.md); `ip`, `ss`,
  `nc`, `curl`, `wget`, `ping`, `traceroute`, `host`; computers on the same
  network by [name](tools/names/README.md); [the time](tools/timed/README.md)
  from the network (#181).
- [Printing](tools/print/README.md) without drivers, on printers in the
  network and on USB, and "Print..." in the programs. [Folders of other
  computers](tools/folders/README.md), over SSH and as Windows shares them
  (#183). [Scanning](tools/scan/README.md), and the files of [cameras and
  phones](tools/usb/README.md) in the file manager (#184).
- [PDF documents](tools/apps/documents/README.md): a window that shows, searches,
  prints and fills in forms, and `pdftotext`, `pdfinfo`, `pdftoppm` (#183).
- [Films](tools/apps/films/README.md): a player with a window for MP4, Matroska
  and WebM, with H.264, VP8, VP9 and AV1, HDR, subtitles, and work on several
  processors (#179, #184). H.265 and HEIC are left out unless somebody builds
  them ([ADR 43](docs/adr/0043-h265-is-left-out-of-builds.md)).
- [`git`](tools/git/README.md), [`make`](tools/help/pages/en/commands/make.md), [`vi`](tools/vi/README.md),
  and [`crontab`, `at`, `batch`](tools/cron/README.md), written in OMG and
  compared with the usual ones (#183).
- [The Game Boy emulators](tools/apps/gameboy/README.md) as a program of the
  desktop, with cheats, going back in time, and a cable for two players (#183).
- [A window for programs](tools/apps/software/README.md): find, install, update
  and remove them (#162).
- The browser remembers sites, has bookmarks, private windows and downloads,
  chooses text, and can be used with the keyboard alone (#162). It shows SVG,
  grids and fonts of pages, and knows modules, custom elements, streams and
  the forms of today (#184).
- Batteries, the lid and sleep; headsets on USB and several sound cards; the
  processor's ways around Meltdown, Spectre 2 and MDS; seccomp; reports of
  what crashed; USB devices, raw sockets and network cards made by programs,
  so that Node.js, Java, PostgreSQL, tcpdump, nmap, gdb and OpenVPN as Ubuntu
  builds them run (#179).
- The kernel runs on 64-bit ARM, on one handheld
  ([guide](tools/rg35xxsp/README.md), #179).

### Added: everything else

- Engineering records: [STATUS](STATUS.md), [ROADMAP](ROADMAP.md),
  [BACKLOG](BACKLOG.md), [ARCHITECTURE](ARCHITECTURE.md), this file,
  [decision records](docs/adr/README.md) and
  [engineering notes](docs/engineering/README.md).
- [`benchmarks/`](benchmarks/README.md): one command that measures the
  language on every back end, the toolchain, and how long OMG OS takes
  to boot.
- A `docs` test suite: links, headings, and template tags that would
  stop the website from building.
- OMG OS boots in QEMU on every pull request. The kernel's self-test
  ends with a verdict, and the suite types commands, reboots, and breaks
  the scheduler on purpose to show that it can fail (#137).
- The tests of OMG-Craft, OMG-GPT and Pulse run in CI, and OMG-DOOM has
  some (#139).
- [`tools/desktop/`](tools/desktop/README.md): a window server written in
  OMG. It shows the windows of OMG programs side by side, unchanged, with
  frames, keyboard layouts and a clipboard, in a window on Linux or
  driven by a script with no screen. The first part of a desktop made of
  programs ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)).
- The window server shows itself on a bare screen too, on OMG OS and
  with Linux's `/dev/fb0`.
- [The shell of the desktop](tools/desktop/README.md#the-shell): a bar, a
  launcher that finds installed programs, a background, messages from
  programs, a light and a dark theme, settings in one file.
- [A window for the settings](tools/apps/settings/README.md) of the
  desktop and of OMG OS's network, and window frames that follow theme
  and scale.
- `tools/lib/clock.omg`: the date and the time where the user is, with
  the time zones of the world built in.
- Optional types, `proc add(a: Int, b: Int): Int`, which hold on every back
  end, and `omg --check` finds values of a wrong kind in any program
  ([ADR 13](docs/adr/0013-optional-types.md), #158, as all that follows
  about the language).
- `std/workers` does work on all processors
  ([ADR 16](docs/adr/0016-workers-are-copies.md)).
- Programs on Linux can use shared libraries without a C compiler.
- What a shell needs for job control, signals that a program hears, IPv6,
  and paths that are names in an open folder
  ([ADR 22](docs/adr/0022-names-in-an-open-folder.md)).
- An expression may go over several lines, behind an operator and between
  parentheses; numbers and texts can be laid out inside of a text,
  `f"{price:.2}"`; parameters can have default values
  ([ADR 27](docs/adr/0027-default-values-of-parameters.md)) (#167).
- Calls that commands were missing: a program can become another one, set
  its limits and its `nice`, wait until the disk has everything, cut files
  to a length, give them a second name and other times, make named pipes,
  set a terminal, send single packets, enter groups of machines, and set the
  clock. `files.save` replaces a file as a whole, so that a power cut leaves
  the old one or the new one (#167).
- Raw mode can be translated to C, for x86-64 and 64-bit ARM (#167).
- Machine code for Linux on 64-bit ARM and for macOS on Apple's processors,
  made on any system and without a C compiler: `--target linux-arm64`,
  `--target macos-arm64`. `omg` itself runs there and builds itself
  ([ADR 32](docs/adr/0032-machine-code-for-arm.md),
  [ADR 33](docs/adr/0033-machine-code-for-macos.md), #174).
- `bytes_shared` makes a byte list that a program and its copies have
  together, `window_draw` takes a picture in bytes, and `pty_resize` takes
  every terminal (#174).
- The Game Boy emulators know the colours of the Super Game Boy, the rarer
  cartridges, and light, tilt, gyroscope and rumble. They are the whole
  system of an Anbernic RG35XXSP that starts from
  [a card made here](tools/rg35xxsp/README.md) (#175).
- Archives: the commands `gzip`, `gunzip`, `zcat`, `tar`, `zip` and `unzip`
  ([`tools/unix`](tools/unix/README.md#archives)), and the file manager
  unpacks and makes them. `.xz`, `.bz2` and `.zst`, alone or around a tar,
  are unpacked as well, also by `unxz`, `bunzip2` and `unzstd`.
- 47 commands for OMG OS that scripts and people expect, among them `less`,
  `top`, `watch`, `time`, `timeout`, `pkill`, `sha256sum`, `split`, `join`,
  `comm`, `od`, `tree` and `patch`. What they print was compared with GNU's.
- 16 more: `bc`, `column`, `csplit`, `dd`, `ed`, `file`, `fmt`, `getconf`,
  `iconv`, `nohup`, `pathchk`, `pr`, `tput`, `uuencode`, `uudecode`, `who`.
  `kill` and `timeout` send every signal, and `date` sets the clock.
- Ctrl-Z, `fg`, `bg`, `jobs` and traps for every signal in
  [the command shell](tools/shell/README.md).
- The key Print saves a picture of the screen, and with Alt one of the
  window in front. The window server gives the screen to nobody but the
  shell, and to that only when the key was pressed.
- [`tools/ui/`](tools/ui/README.md): a toolkit for programs with a
  window, from buttons to dialogs, and a text editor made with it.
- [`tools/init/`](tools/init/README.md): the first program of OMG OS,
  which starts all others, and
  [how the system is laid out](docs/adr/0005-layout-and-start.md).
- [`tools/draw/`](tools/draw/README.md): one drawing library for every
  program with a window, with kerning, smooth shapes, shadows, pointers,
  and fonts that come with OMG (#147).
- Programs can start others and talk to them (`process_start`,
  `std/process`), use sockets that are a file on this machine, and have
  up to 64 windows (#151).
- `omg foo.omg` runs machine code: `fib(30)` takes 8 ms instead of 2.2
  seconds. `omg --vm` is the interpreter
  ([ADR 7](docs/adr/0007-omg-runs-machine-code.md), #154).
- `omg --profile` says which procs and lines take the time, and
  `omg --build --debug` makes programs that gdb and perf can read (#154).
- Layouts name the fields of what is in memory in raw mode
  ([ADR 8](docs/adr/0008-layouts-in-raw-mode.md), #154).
- Calls for directories, links, owners, terminals, other processes and
  other users, and `std/files` (#154).
- OMG OS runs ordinary programs built with `omg`, unchanged, in user mode,
  and static C programs, bash and busybox among them: about 145 of
  Linux's system calls, signals, job control, terminals, `/proc` (#149).
- OMG OS uses up to 16 processor cores
  ([ADR 6](docs/adr/0006-several-cores.md)), and a program that sleeps for
  a millisecond gets up after about one, not ten (#157).
- OMG OS has a file system with folders, owners and an order of writes
  that survives losing power, reads and writes FAT disks, and finds USB
  sticks when they are plugged in (#149).
- Drivers for NVMe, USB, HD Audio and Intel's e1000 network cards, UEFI
  start, ACPI, all of the memory; TCP/IP with sockets for programs (#149).
- OMG OS speaks IPv6, and its sockets answer as Linux's do: `ping`,
  `ip`, `netstat` and `traceroute` of BusyBox run on it unchanged (#168).
- **A firewall** for OMG OS. A whole system starts with a rule that lets
  nobody in, and the command `firewall` opens a port (#168).
- Drivers for the disks and network cards of virtual machines (virtio),
  for Realtek's and Intel's network cards, and for network adapters on
  USB. QEMU has one card of each family; nobody has tried the others
  (#168).
- **OMG OS starts into the desktop made of programs** (#156, as everything
  about the desktop below). One command,
  [`build_system.omg`](tools/os/README.md#all-of-the-system), puts the
  kernel, the desktop, all applications, the commands and the compiler on
  one disk, and a test uses that system as a person would.
- **OMG OS builds itself**: on it, `omg` compiles its own source to the same
  bytes as on Linux, and what comes out builds a disk that starts.
- Applications for it: a terminal, a file manager, a system monitor with a
  log viewer, a picture viewer, a calculator ([list](tools/apps/README.md)).
- Files and text can be dragged from one program to another, also to and
  from programs of others on Linux.
- **Programs of others run on OMG OS** when they need threads, shared
  libraries, files in memory or `epoll`: bash, Python, git and Perl as Ubuntu
  builds them. Up to 1,024 programs and threads
  ([ADR 25](docs/adr/0025-who-runs-next.md), #172).
- **A new file system for OMG OS**, [OMGFS 3](tools/os/OMGFS.md): names of 255
  bytes, a checksum for every block, files with several names, and no limit
  that a person meets ([ADR 24](docs/adr/0024-filesystem.md), #173). Disks with
  the one before are refused and not changed.
- [Updates that can be undone](tools/os/update/README.md): a new system is
  tried once, and the old one comes back when it does not work. `omg-install
  --repair` mends a disk that does not start
  ([ADR 12](docs/adr/0012-updates-that-can-be-undone.md), #170).
- Pictures in [WebP](tools/draw/README.md), in the browser, the picture
  viewer, the file manager and as a background. Photos stand upright, as
  the camera noted it (#171).
- The drawing library reads the fonts of the web, WOFF and WOFF2, and
  letters in CFF (#171).
- [A music player](tools/apps/music/README.md) for MP3, FLAC, Ogg Vorbis,
  Opus, AAC and M4A, by artist and album, with lists, which goes on when its
  window is closed and hears the keys for music (#171).
- [Encrypted disks](tools/os/crypt/README.md), as Linux has them (LUKS2)
  ([ADR 15](docs/adr/0015-encrypted-disks.md), #170).
- 39 keyboards with dead keys, second alphabets, and a sign in the bar
  that says which alphabet is on.
- The desktop asks what to do with a program that does not answer, and
  says in time that the disk is nearly full or the battery nearly empty.
  [Disk space](tools/apps/space/README.md) shows what takes the room.
- [Help](tools/apps/help/README.md) on the machine itself: 11 guides, and a
  page for each program and each command, found by words. F1 opens the page
  about a program, and `man` shows them in a terminal.
- [A command shell](tools/shell/README.md) that does what `dash` does, and
  [commands](tools/unix/README.md) from `ls` to `awk` that print what GNU's
  print: 58 of them.
- [Users](tools/login/README.md): a login screen, passwords, the command
  `admin`, a screen that locks itself, home directories that are private
  ([ADR 10](docs/adr/0010-users-and-logging-in.md)).
- [Sound](tools/desktop/sound/README.md) on OMG OS, with a volume for each
  program, in the bar and in the settings.
- [An installer](tools/os/install/README.md) that puts OMG OS on a whole
  disk and erases what was there, after asking, in text or in a window
  ([ADR 9](docs/adr/0009-an-installed-disk.md)).
- [A fuzzer](tests/fuzz/README.md) for the compiler and the back ends,
  and the C runtime under sanitizers in CI (#143).
- [Releases](docs/agents/releasing.md) from a tag, and a comparison of
  speed on pull requests that change the toolchain (#152).
- OMG OS protects its memory, and a fault ends one task instead of the
  machine (#142).
- OMG OS finds SATA disks, and so has files on QEMU's `q35` board (#141).
- The browser keeps pages of different sites apart: what scripts may
  read and send (CORS), whose cookies go where, what other sites hear
  about a page ([ADR 17](docs/adr/0017-pages-kept-apart.md)). Before, a
  page could read the user's files and what other sites have. It also
  refuses certificates that their authority has taken back
  ([ADR 14](docs/adr/0014-revoked-certificates.md)), knows names that
  nobody owns, such as `co.uk`, and the curve P-521 (#161).
- The browser's cryptography is checked against 6,320 questions of
  Project Wycheproof (#146, #161).
- Raw mode has what a kernel needs, and
  [a guide for programs of your own](docs/12-raw-mode.md) (#145).
- `scripts/check-bin.sh`, and so CI, fails when `bin/std` is not a copy
  of `std/`.

### Changed

- Objects are faster, calling a method five times and making one three times;
  a program with much in memory stands still for 1 to 4 ms where it was
  hundreds; texts are read and searched in half the time
  ([figures](https://github.com/sentrychris/omglang/pull/178), #178).
- A program is somewhere else in memory each time it is started
  ([ADR 40](docs/adr/0040-programs-anywhere-in-memory.md), #178).
- A proc of a module is a proc also as a value, and calling a text is a
  TypeError (#178).
- A new window goes beside the others, and open programs follow the theme and
  the size of letters at once. Copying, deleting and searching in the file
  manager happen in a second process, so that a slow disk stops no window
  (#183).
- Programs leave out procs that nothing in them can call: the calculator is
  13% smaller, `ls` 17%. The kernel of OMG OS needs 18% fewer instructions
  for the same work, because small procs in raw mode go in place of their
  calls (#174).
- JavaScript made from OMG keeps whole numbers as Numbers: a loop of 30
  million steps takes 190 ms instead of 900. A page that hands values to OMG
  gives a Number for an Int and `new OmgFloat(x)` for a Float (#174).
- The Game Boy Advance emulator runs large games at full speed on one core
  of a Cortex-A53, and all three behave much more like the consoles
  ([what passes](tools/gb/ACCURACY.md)). EEPROM saves of the Advance that
  older versions wrote have to be started anew (#175).
- Programs are faster: against the version before, `sha256` takes 53% of the
  time, `errors` 71%, `dicts` 75%, `sort` 92%. The compiler knows what
  most variables hold, a row of `if op == 1 … elif op == 2 …` is a jump
  table, and loops outside of a proc are as fast as in one
  ([figures](https://github.com/sentrychris/omglang/pull/167)).
- `fib(25)` in the playground takes 1.1 seconds instead of 17: OMG becomes
  JavaScript with loops and expressions of its own, and `omg` in it has
  2.8 MB instead of 25.1 (#167).
- A program's own proc goes before a builtin of the same name, and two procs
  of one name in a file are a SyntaxError (#167).
- Values that hold each other are given back
  ([ADR 18](docs/adr/0018-values-that-hold-each-other.md)), and in machine
  code a caught error leaves nothing in memory. 200,000 pairs of parent and
  child take 7 MB instead of 100 (#158).
- `omg` builds itself in three quarters of the time; `sort` is 27% faster,
  `errors` 18%, `trees` 16% (#158).
- Loops, fields of objects and dicts are faster on x86-64: the planets of
  `nbody` 308 → 49 ms, `mandelbrot` 143 → 55 ms
  ([figures](https://github.com/sentrychris/omglang/pull/154)). Sorting with
  a proc that compares is 12% slower (#154).
- A syntax error shows its line and what is wrong with it, and up to ten
  are reported at once (#154).
- A full disk is an error for the program that writes. Before, what did
  not fit was lost without a word (#154).
- Windows of the toolkit speak to the X server themselves, so they can ask
  before they close. `OMG_WINDOW=runtime` brings the old way back.
- `grep` in `tools/unix/` takes regular expressions, as GNU's does.
- The tests run side by side: about four minutes on four processors
  without OMG OS, down from more than ten.
- CI leaves macOS out of pull requests that only touch pages, OMG OS,
  benchmarks or the editor extension. `main` is always tested on all
  three systems, and a run there is no longer cut short by the next
  merge.
- Connections between two programs on OMG OS carry about seven times as
  much: 73 MiB/s instead of 10 in QEMU, with calls of 64 KiB (#168).

### Fixed

- `file_close` says when the last part of a file could not be written. Before, a
  file that was moved to another device could be lost without a word (#178).
- An error that passes a `finally` keeps its own text (#178).
- A key that goes down in a window always comes up, also when the keyboard
  goes to another window meanwhile (#178).
- When all memory is used OMG OS ends the program that has the most, says so
  in words, and goes on (#183).
- A name of a proc's own that was never set there could mean that of the
  proc around it; programs built through C ended when 257 `try` were open;
  machine code kept two small values after a caught error (#174).
- `admin` and `passwd` tell the terminal not to show the password before
  they ask for it (#174).
- `sin`, `cos` and `tan` are right for numbers of any size on x86-64, and
  numbers with many digits are read as the nearest one there is (#167).
- `omg` compiled a second program in the same process with addresses of the
  first one. The installer of OMG OS was built that way; no effect was seen
  (#167).
- On OMG OS a program whose folder was on a stick that was pulled out stood
  in `/` afterwards. Now its folder is gone, as on Linux. Programs tied to one
  core no longer wait behind those that compute (#167).
- What is typed right after the key with the logo goes to the launcher, and
  not to the window in front while the launcher opens. The key that locks the
  screen locks it at once, so that a password typed too early reaches no
  window.
- The key Print saves its picture also when the disk is slow (#173).
- Security: `crypto.getRandomValues()` in the browser gave typed arrays back
  as zeros, so keys that a page made from it could be known (#171).
- JPEG pictures have the colours that they should: the reader was far off for
  70 of 200 random files. A photo of 12 million pixels takes 0.53 s instead
  of 1.40 (#171).
- OMG OS took a stick that Windows had encrypted for a FAT disk, and writing
  to it would have damaged it (#171).
- A USB stick that is pulled out during a copy no longer stops OMG OS (#172).
- On OMG OS with an NVMe or SATA disk, one program that works with
  files without a pause could keep all other programs from the disk for as
  long as it ran.
- In the command shell Ctrl-Z is no longer lost when it comes between two
  programs of a line, and a trap for `CHLD` no longer ends the shell.
  `wait` no longer says that a halted job which was just killed has
  only stopped.
- In machine code a loop inside another loop could spoil the counter of the
  outer one, which then ran for ever or counted wrong (#158).
- `""` is no path any more. It was the current folder, so
  `files.remove_tree("")` removed folders at the root of the disk that had
  the names of those in the current one (#158).
- `ls` does what all its options say, `unzip` has `-D`, and `touch -a` no
  longer changes the wrong time.
- Somebody who may write in a folder could have `rm -r`, `find -delete`,
  `chmod -R`, `chown -R` or `cp -r`, run there by root, work on files
  elsewhere, with a link put in the way at the right moment.
- The boot checks of OMG OS hold on computers that stand still for moments,
  which failed one run in a few. They found a processor core that stopped
  taking interrupts, and a sleep without an end that ended at once (#159).
- The kernel of OMG OS keeps the right time when one of its first
  measurements of the processor's speed is wrong (#165).
- Of several servers that started at the same moment on one socket file, a
  later one could take it from an earlier one (#154).
- An import that was first met inside a proc crashed the program or left
  its names unset (#154).
- Objects of classes with methods are given back, and strings in C
  builds: 100,000 rounds of three objects kept 105 MB, now under 1 MB
  (#151).
- Eleven differences between the back ends that the fuzzer found, and a
  crash on text that is not UTF-8 (#151).
- Numbers are read from text the same way on every back end. C builds
  refused very small and very large ones, which kept the macOS CI job
  red from 2026-12-07 on, and took text such as `" 1.5"` and `"0x10"`
  that the others refuse (#138).
- OMG-DOOM: a door no longer closes on an enemy, and the light of a
  keycard goes when the card is taken (#139).
- Large dicts are fast in C builds, which compared each key with all the
  others (#145).
- The browser refuses certificate chains that `openssl` refuses too: an
  authority that may not sign, limits to certain names, signatures in
  forms that the standards do not allow (#146).
- OMG OS refuses to save a file that does not fit, instead of saving a
  part of it (#142).
- OMG OS no longer gives up on a disk that takes a second to write out
  its cache, which lost the file being saved.
- The website builds again. It had failed since 2026-12-08, when a page
  mentioned a template tag that the site's own template engine tried to
  run. Four pages had also lost their double braces.

### Removed

- The desktop inside the kernel of OMG OS, its ten applications and the
  small interpreter for scripts. The desktop of programs has taken their
  place, and `omg` runs scripts. The kernel shows
  [a console](tools/os/README.md#the-console) until a program takes the
  screen, and is a fifth smaller.
- `omgcraft.exe`, `omgos.img` and `omgos.vhd` from the repository root.
  They are built files, and the images no longer matched the kernel.
  `bin/omg tools/os/build_os.omg omgos` makes the images again.

## 2026-12

### Language and toolchain

- Classes with inheritance, `super`, `static`, `is` and callable objects.
- Ranges, `in`, `?:`, `??`, `|>`, `**`, comprehensions, destructuring,
  spread, stepped slices, `match`, `finally`, bare `return`.
- `omg --fmt`, `omg --test`, `omg -e`; a peephole optimiser and constant
  folding.
- Floats are computed in SSE2 registers on x86-64. The C back end works
  out types over the whole program and keeps plain numbers unboxed.
- A standard library of 17 modules, imported as `"std/..."`.
- Calling C from OMG without `libffi`, callbacks included.
- Bare-metal output from the x86-64 back end.

### Programs

- OMG OS: a kernel, a desktop and ten applications that boot from a disk
  image written entirely by an OMG program. An edition for the web, and
  one for the RG35XXSP handheld.
- An emulator for Game Boy, Game Boy Color and Game Boy Advance.
- OMG-DOOM, OMG-Craft, OMG-GPT, and the Pulse web framework.

## 2026-11

- A web browser with its own JavaScript engine and TLS (#135).
- Byte lists and `bytes_copy` (#134).
- A video player: windows, sound, MP4, H.264 and AAC (#132).
- The VS Code extension rewritten around a port of the compiler's front
  end (#131).
- An HTTP server that serves many connections at once (#130).

## 2026-05

- Floats (#120), tracebacks and the second bytecode format (#128), one
  `omg` command (#126), a SQL database (#127).
