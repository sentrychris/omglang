# Decision records

One page for each decision that later work has to live with: what was
decided, why, and what it costs. They are numbered and never deleted. A
decision that changes gets a new page, and the old one says which page
replaced it.

| No. | Decision | State |
| --- | -------- | ----- |
| [1](0001-engineering-records.md) | Engineering records live in the repository | accepted |
| [2](0002-programs-on-omg-os.md) | OMG OS runs the Linux executables that `omg` builds | accepted; built |
| [3](0003-one-writer-for-src-and-bin.md) | One thread at a time changes `src/` and `bin/` | accepted |
| [4](0004-the-desktop-is-programs.md) | The desktop is ordinary programs that speak what OMG programs already speak | accepted; built |
| [5](0005-layout-and-start.md) | How OMG OS is laid out, and what starts what | accepted; built |
| [6](0006-several-cores.md) | OMG OS runs on several cores under one kernel lock | accepted |
| [7](0007-omg-runs-machine-code.md) | `omg foo.omg` runs machine code, in its own process | accepted |
| [8](0008-layouts-in-raw-mode.md) | Raw mode names what is where in memory | accepted |
| [9](0009-an-installed-disk.md) | An installed disk has a GPT, two ways to start, and one OMGFS | accepted; built |
| [10](0010-users-and-logging-in.md) | Users, passwords and logging in | accepted; built |
| [11](0011-packages.md) | Packages: source from places that anyone can run, signed | accepted; built |
| [12](0012-updates-that-can-be-undone.md) | Two systems on a disk; an update is tried once and has to prove itself | accepted; built |
| [13](0013-optional-types.md) | Types may be written, and what is written holds | accepted; built |
| [14](0014-revoked-certificates.md) | The browser looks for revoked certificates on the authorities' lists | accepted; built |
| [15](0015-encrypted-disks.md) | Encrypted disks are LUKS2, and the kernel only knows keys | accepted; built |
| [16](0016-workers-are-copies.md) | Work on several processors is done by copies of the program | accepted; built |
| [17](0017-pages-kept-apart.md) | The browser keeps pages apart as the standards say, with Chromium as the judge | accepted; built |
| [18](0018-values-that-hold-each-other.md) | Values that hold each other are looked for now and then | accepted; built |
| [19](0019-reading-the-screen-aloud.md) | Programs tell a screen reader what the user is at, and the voice is our own | accepted; built |
| [20](0020-what-the-browser-remembers.md) | What the browser remembers stands in files that running browsers share without a lock | accepted; built |
| [21](0021-input-methods-in-the-program.md) | Input methods run in the program that is typed into | accepted; built |
| [22](0022-names-in-an-open-folder.md) | A path can be a name in a folder that is open | accepted; built |
| [23](0023-usb-sticks.md) | Whoever is logged in may open, eject and erase USB sticks | accepted; built |
| [24](0024-filesystem.md) | OMGFS 3: nothing is written over, everything has a checksum | accepted; built |
| [25](0025-who-runs-next.md) | Whoever has had least of the processor runs next, and the kernel's memory grows | accepted; built |
| [26](0026-the-desktop-in-other-languages.md) | Texts stand in the programs in English and are looked up when they are shown | accepted; built |
| [27](0027-default-values-of-parameters.md) | A parameter can have a default value | accepted; built |
| [28](0028-backups.md) | A backup is a directory of ZIP files that any computer can read | accepted; built |
| [29](0029-beside-another-system.md) | OMG OS beside another system: three partitions of its own, and nothing else written | accepted; built |
| [30](0030-filesystems-as-programs.md) | Filesystems of other systems are programs, which speak FUSE | accepted; the programs are built |
| [31](0031-folders-of-other-computers.md) | Folders of other computers are ordinary directories, and a program of the user answers for them | accepted; built |
| [32](0032-machine-code-for-arm.md) | Machine code for ARM comes from the same back end, with its instructions apart | accepted; built |
| [33](0033-machine-code-for-macos.md) | Programs for macOS call its C library, and `omg` writes and signs the file | accepted; built |
| [34](0034-sleep.md) | Sleep is standing still, and a program decides when | accepted; built, on no real notebook yet |
| [35](0035-braille-displays.md) | The screen reader writes Braille itself | accepted; built |
| [36](0036-objects-have-shapes.md) | An object has a number for its class and its fields in their order | accepted; built |
| [37](0037-wifi-as-a-program.md) | Wi-Fi is a program, not a part of the kernel | accepted; built, tried with one real card and no real adapter |
| [38](0038-a-guest-from-a-stick.md) | OMG OS from a stick is a guest: all in memory, and nothing else is written to | accepted; built, tried on one laptop |
| [39](0039-binaries-anybody-can-check.md) | Built programs are the same everywhere, and CI compares `bin/` with its source | accepted; built |
| [40](0040-programs-anywhere-in-memory.md) | A program is somewhere else in memory each time | accepted; built |
| [41](0041-a-window-is-a-program.md) | Each window of the browser is a program, and saves its own files | accepted; built |
| [42](0042-errors-have-kinds.md) | Errors have kinds, and a program can have its own | accepted; built |
| [43](0043-h265-is-left-out-of-builds.md) | H.265 is in the repository and in no build by default | accepted; built |
| [44](0044-touchpads-as-a-program.md) | Touchpads on I2C belong to a program, which asks instead of waiting for interrupts | accepted; built, tried with one real one |
| [45](0045-a-program-gives-up-its-rights.md) | A program gives up all its rights at once, or none | accepted; built, not on Windows |
| [46](0046-programs-for-everybody.md) | Programs for everybody: fetched by a person, checked by root, built by a user that nobody is | accepted; built |
| [47](0047-pictures-in-shared-memory.md) | Large pictures lie in memory that the program and the window server share | accepted; built |
| [48](0048-writing-to-disks-of-windows.md) | Disks of Windows can be changed, when somebody asks for it | accepted; built, `chkdsk` finds nothing wrong, no disk of a person tried |
| [49](0049-pages-without-rights.md) | A page runs in a process without rights | accepted; built, on Windows without the lock |
| [50](0050-what-strangers-send-has-no-rights.md) | What strangers send over Wi-Fi is read by a program without rights | accepted; built |
| [51](0051-signatures-in-documents.md) | Signatures in documents: the key stays in the window, and a name is believed only when the user says so | accepted; built |
| [52](0052-writing-to-disks-of-linux.md) | Disks with ext4 can be changed, and its own journal keeps them whole | accepted; built, `e2fsck` and Linux find nothing wrong, no disk of a person tried |
| [53](0053-a-page-in-a-frame-is-a-page-of-its-own.md) | A page in a frame is a page of its own, and the browser puts pictures, clicks and messages together | accepted; built |
| [54](0054-a-spreadsheet.md) | A spreadsheet: an engine without a window, Excel's rules, and what cannot be kept is said before it is lost | accepted; built, compared with LibreOffice only |
| [55](0055-a-word-processor.md) | A word processor: a document is a value, and what cannot be kept is said before it is lost | accepted; built, compared with LibreOffice only |
| [56](0056-calendars-are-files-that-programs-share.md) | Calendars and address books are files that several programs share, and one of them talks to servers | accepted; built, with no real provider tried |
| [57](0057-files-are-tested-once.md) | The same files are tested once, by several machines | accepted; built |
| [58](0058-how-deeply-a-processor-sleeps.md) | How deeply a processor sleeps: a program says what there is, and the kernel chooses | accepted; built, on no real processor yet |
| [59](0059-checking-a-disk-in-use.md) | The disk of a running system is checked from a state that is held, and repaired by a program | accepted; built, no disk tried that broke by itself |
| [60](0060-pages-of-documents.md) | Pages of PDF documents: written anew when they change, never when somebody has signed; the time comes from a service that the user names | accepted; built |
| [61](0061-passwords-that-programs-keep.md) | Passwords that programs keep: in an encrypted file that opens with the login | accepted; built |
| [62](0062-mails-are-read-from-the-disk.md) | Mails are read from the disk, and one process for each account talks to the server | accepted; built, tried with made-up servers, Dovecot and Postfix only |
| [63](0063-scripts-reach-into-frames.md) | Scripts that reach into a frame of their own site ask its process, and take turns | accepted; built |
| [65](0065-a-debugger-of-our-own.md) | A debugger of our own: machine code, built so that every variable can be seen, held by a small program | accepted; built, Linux on x86-64 |
| [66](0066-reading-scans.md) | Reading scans: the networks of Tesseract (Apache 2.0), everything around them written in OMG; words go behind the picture, and only when somebody asks | accepted; built, compared with Tesseract on real pages |
| [67](0067-signed-and-encrypted-mails.md) | Signed and encrypted mails: the first key from an address counts, and one process has the secrets | accepted; built, compared with GnuPG and openssl only |
| [68](0068-bluetooth-in-two-programs.md) | Bluetooth is two programs, and the one that listens to strangers does not keep a key | accepted; built, tried with imitated adapters and Bumble only |
| [69](0069-the-high-tones-of-he-aac-are-left-out-of-builds.md) | The high tones of HE-AAC are in the repository and in no build by default | accepted by the coordinator, the owner has not decided; built |
| [71](0071-copies-on-windows.md) | Copies of a program on Windows: started anew, with the memory of the first | accepted; built, tested in Wine |
| [72](0072-several-programs-in-one-file.md) | Several programs in one file, which looks at its name | accepted; built, tested |
| [74](0074-a-manual-that-is-run.md) | A guide from the first line on, and a manual whose examples are run | accepted; built, two pages about the web wait for the library |
| [75](0075-types-for-whole-programs.md) | Types for whole programs: names, procs, fields, interfaces, type parameters | accepted; all but type parameters are built |
| [76](0076-tasks.md) | Many things at once: tasks that change places where they wait, and copies for more processors | accepted; coroutines are built, tasks are not |
| [77](0077-one-style-for-the-library.md) | One style for the standard library | accepted |
| [78](0078-databases.md) | Databases: SQLite through its own library, PostgreSQL by its protocol | accepted; SQLite is built, tested on Linux |
| [79](0079-the-network-in-the-library.md) | HTTP, TLS, WebSockets and compression are in the standard library | accepted |
| [80](0080-operators-for-classes.md) | A class can say what operators do with its objects; the compiler asks, the runtimes do not | accepted; built, tested |
| [81](0081-packages-for-everybody.md) | Packages for everybody: Git repositories, and a list that needs no server | accepted; built, tested; the list is not set up |
| [82](0082-the-same-omg-on-every-system.md) | The same OMG on every system, and one line that installs it | accepted; built, tested; windows on macOS and Windows on ARM are open |
| [83](0083-what-stays.md) | What stays from version to version, and how something goes away | accepted; what holds from 1.0 on is a proposal |
| [84](0084-generators.md) | Generators: a proc with a `yield` hands out one value after the other, and a `for` ends it however it ends | accepted; built, tested |
| [85](0085-defer.md) | `defer` does something when the block ends, whichever way | accepted; built, tested |
| [86](0086-arguments-with-names.md) | `f(1, width: 3)`: an argument can name its parameter, whatever is called | accepted; built, tested |
| [87](0087-patterns-and-enums.md) | `case < 0`, `case is Circle if ready`; patterns take dicts and lists apart, also in a `case`; `enum` | accepted; the first of three steps built, tested |
| [90](0090-a-place-is-a-line-and-a-column.md) | A place is a line and a column in one number, and each instruction has the place of what fails in it | accepted; built |
| [91](0091-one-language-server.md) | One language server for every editor; VS Code carries it as JavaScript | accepted; built, tested in VS Code and Neovim |
| [92](0092-the-debugger-on-every-system.md) | The debugger on every system: where machine code cannot be held, the bytecode interpreter runs the program | accepted; built, tested on Linux on x86-64, in Wine and in QEMU for ARM |
| [93](0093-kinds-of-errors-have-parts.md) | A kind of error can have parts, and errors of the system say what they are | accepted; built, tested |
| [94](0094-the-language-is-tested-first.md) | A change to the language is tested first with what it can break | accepted; built |
| [95](0095-a-name-that-nothing-declares.md) | A name that nothing declares is an error before the program runs | accepted; built |
| [96](0096-fields-of-one-object-are-found-together.md) | Several fields of one object are found together, in machine code | accepted; built |
| [97](0097-patterns-as-everywhere-else.md) | Patterns mean what they mean everywhere else, and take a text apart | accepted; built, tested |
| [98](0098-the-name-of-a-builtin-is-a-value.md) | The name of a builtin is a value, as that of a proc is | accepted; built |
| [99](0099-tests-are-procs.md) | Tests are procs whose names begin with `test_` | accepted; built, tested |
| [100](0100-which-statements-ran.md) | `omg --cover` counts statements, in the program itself | accepted; built, tested |
| [101](0101-numbers-that-wrap-round.md) | Numbers that wrap round at 64 bits are asked for by name | accepted; built |
| [102](0102-bytes-are-searched-by-a-builtin.md) | Bytes are searched by a builtin, `bytes_find` | accepted; built |
| [103](0103-texts-in-lists-are-in-quotes.md) | Texts inside lists and dicts are shown in quotes, and `none` as a word | accepted; built, tested |
| [104](0104-one-way-to-write-a-program.md) | One way to write a program, and `omg --fmt` writes it | accepted; built |
| [105](0105-a-variable-is-called-by-its-name.md) | What a program declares goes before a builtin of the same name, also when it is called | accepted; built, tested |
| [106](0106-what-becomes-an-error-before-1-0.md) | What becomes an error before 1.0 (texts as numbers, `int(none)`, `0 ** -1`, leaving a `finally`), and what stays | accepted; built, tested |
| [107](0107-a-wrong-number-of-values.md) | A call with a wrong number of arguments is an error before the program runs | accepted; built, tested |
| [108](0108-an-import-runs-where-it-is-reached.md) | A file runs where an import of it is first reached | accepted; built, tested |
| [109](0109-small-procs-without-a-call.md) | Small procs without a call, in machine code | accepted; built, tested |
| [111](0111-exact-decimal-numbers.md) | Exact decimal numbers: a class in std/decimal that never rounds by itself | accepted; built, tested |
| [113](0113-yaml-as-its-standard-says.md) | YAML is read as version 1.2 of its standard says, and never guessed | accepted; built, tested |
| [114](0114-an-object-says-what-is-written-for-it.md) | An object says itself what is written for it, with `to_data()` | accepted; built, tested |
| [115](0115-none-is-shown-as-none.md) | `none` is shown as the word `none`, and is no key of a Dict | accepted; built, tested |
| [116](0116-a-name-again-in-another-block.md) | At the top level, `alloc` may name the same variable in separate blocks | accepted; built, tested |
| [117](0117-words-in-the-terminal.md) | `omg --doc` says what something does | accepted; built, tested |
| [118](0118-a-uuid-is-a-text.md) | A UUID is a text | accepted; built, tested |
| [119](0119-a-mail-is-a-dict.md) | A mail is a dict, and a text in it is one person; sending goes encrypted, and to all or nobody | accepted; built, tested |
| [120](0120-the-certificates-a-system-trusts.md) | `system_authorities()`: the certificates that Windows and macOS trust | proposed |
| [121](0121-texts-that-are-not-utf-8.md) | Texts that are not UTF-8 are read by std/charset, and nothing is guessed unasked | accepted; built, tested |
| [123](0123-secrets-in-constant-steps.md) | Secrets are worked on in constant steps, by two private builtins | accepted; built, tested |
| [124](0124-what-unpacking-may-never-do.md) | Archives: tar and zip in the library, and what unpacking may never do | accepted; tar is built |

To add one, copy the headings of a page here: *Context*, *Decision*,
*Why not something else*, *Consequences*. Keep it to a page.
