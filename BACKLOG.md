# Backlog

Work to do, most valuable first within each lane. An item is meant to
fit one thread of work and one or a few pull requests. The order comes
from what blocks other work, then from what hurts users most.
[ROADMAP.md](ROADMAP.md) says where it all leads.

**Lanes.** Items in different lanes can run at the same time. Items in
one lane touch the same files, so they run one after another.

| Lane | Touches | Rule |
| ---- | ------- | ---- |
| L, language | `src/`, `bin/`, `std/`, `vscode/` | Several at once, but one thread joins all changes to `src/` and builds `bin/`: it is a committed binary, and two rebuilds cannot be merged ([ADR 3](docs/adr/0003-one-writer-for-src-and-bin.md)). The others send commits without `bin/`. What programs can see needs a decision first |
| K, kernel | `tools/os/kernel/` except drivers in files of their own | One thread at a time |
| D, drivers | A new file each in `tools/os/kernel/`, and one call from `main.omg` | Several at once |
| G, desktop | `tools/desktop/`, one folder or file for each item | Several at once. Ordinary OMG programs, written and tested on Linux ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)) |
| I, installing | `tools/os/` outside `kernel/` | One thread at a time |
| T, tests and tooling | `tests/`, `.github/`, `scripts/`, `benchmarks/` | Several at once |

**Size.** S: hours. M: a day or so of agent time. L: several pull
requests; split it before starting.

**State.** *open*, *begun* (with the branch), *taken* (with the pull request
once there is one), *after* or *blocked by* another item, which it needs
first, or *needs a person*. Finished items move to
[CHANGELOG.md](CHANGELOG.md).

[docs/HANDOFF.md](docs/HANDOFF.md) says how to go on, and the pages in
[docs/handoff/](docs/handoff/README.md) have for each part what comes next in
more detail than fits here. Until 2026-12-30 about thirty agents worked on this
list at once; since then nobody does. **"Taken" means now that the work lies on a branch**, most of it
finished: [the table](docs/handoff/waiting/README.md) says where, and what was tested.

## Next

**The language comes first since 29 December 2026** ([milestone 8](ROADMAP.md#8-a-language-for-production)).
The other lanes rest: what is there gets repairs, and nobody starts anything new in them. Their
items stay in the list for later.

| Lane | On branches | Free, and why it comes first |
| ---- | ---------- | ---------------------------- |
| L | L24, L31, L33, L52, L53, L60 to L68, L75, L79 to L81 | **To bring to `main` what waits** ([in this order](docs/handoff/waiting/README.md#what-to-do-in-order-of-value)); after that [what OMG lacks for production](docs/handoff/waiting/production-gaps.md); L59 is small |
| T | shorter test runs (T37) | |

**Numbers.** New items take the next free one: L83, K67, D9, G74, I14, T44, P3.
Those below them that are not in this list are given out, to work on branches. New decisions: 135.

## What only a person can do

| Item | What |
| ---- | ---- |
| T9 | **Say which hardware works.** So far [one laptop](docs/handoff/disks-and-devices.md#the-first-laptop). Start OMG OS from [a stick](tools/os/stick/README.md), which writes nothing to the computer, and keep the report it makes. Then a page of machines, filled in only by people who tried them |
| K27 | **Cards of real machines.** Drivers for Realtek's RTL8168 family, Intel's from the 82574 to the I210 and I350, adapters and phones on USB (ECM, NCM, RNDIS), Wi-Fi sticks with the MT7601U, and Intel's cards from the Wireless-AC 9461 to the Wi-Fi 6E AX211 inside of notebooks. QEMU has one card of each wired family, the Wi-Fi chips were only imitated, except for one 9461 that has joined two networks ([how to read its log](tools/wifi/README.md#how-a-try-went)). [The README](tools/os/README.md) lists what nobody has tried. Not there: 2.5 Gbit/s, other Wi-Fi chips |
| K29 | **A review of its security by somebody else.** Passwords, the login service, `admin`, the checks on system calls, and all cryptography (TLS, SSH, SMB, WPA, LUKS2, packages) were attacked only by those who wrote them and by another thread of this project |
| I9 | **Who signs updates.** The key of the project has to be made and kept by a person. With it, updates from the network and a job that makes them |
| G47 | **Readers for 18 languages, and users of the screen reader.** No native speaker has read the translations, heard the voices or written with the input methods; nobody blind has used the reader, and no real Braille display was plugged in |
| P1 | **A name at pool.ntp.org.** Its time servers want an application from whoever gives out a system ([network](docs/handoff/network.md)). Until then OMG OS asks another server |
| P2 | **Mail from Microsoft, and from Google without an app password.** Their servers want a program that somebody has registered with them (OAuth 2), which needs an account and saying yes to their terms. Without it Outlook.com and Hotmail do not work in [Mail](tools/mail/README.md), and Google only with an app password |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L52 | M | taken | **Faster compiled programs**, each step measured with the programs in `benchmarks/`, and [beside other languages](benchmarks/README.md#beside-other-languages) |
| L53 | M | taken | **Mistakes in the compiler**: programs made at random have to do the same on the VM and in all three back ends |
| L60 | M | taken | **OMG easy to learn** ([milestone 8](ROADMAP.md#8-a-language-for-production)). The [guide](docs/guide/README.md) and the pages of the library are there. Next: pages about the web, when HTTP is in `std/`, and what newcomers stumble over |
| L61 | L | taken | **Types for everything that has a name** ([decision 75](docs/adr/0075-types-for-whole-programs.md)). Names for types, types of procs and of fields are there; next: interfaces, type parameters; checked before running, and used for speed |
| L62 | L | taken | **Several things at once** ([decision 76](docs/adr/0076-tasks.md)): tasks that wait beside each other, time limits, stopping them, and work on all processors. The first of five steps is there, coroutines in every back end; an object that holds its own coroutine is never given back once that has begun and not ended |
| L63 | L | taken | **The standard library**: one style, databases, logging, and what else real programs need |
| L64 | L | taken | **HTTP, TLS, WebSockets and compression in `std/`**, from what `tools/` has. The cryptography needs a review by somebody else before anybody should bet on it (K29) |
| L65 | L | taken | **What the language lacks**: generators, arguments with names, patterns with names, big integers. `defer` and operators for classes are there |
| L66 | M | taken | **Packages for the public**: `omg-pkg` takes them from Git repositories and publishes to a public list. The list itself is left: a repository `omg-packages` and two keys, which only the owner can make ([steps](docs/14-keeping-a-list.md)). Later, if somebody needs it: a list is fetched whole each time (12 MB at 20,000 versions), limits at run time on what a package may do, packages in a folder of a repository |
| L67 | M | taken | **Windows, macOS and ARM as good as Linux on x86-64**, with tests on real machines. Macs with Intel processors and Windows on ARM have machine code; there are installers and packages, terminals on Windows, windows and sound on macOS. Left: dead keys (L31), the same programs measured on all systems, and accounts for publishing at winget, Homebrew, Scoop, the AUR (the owner) |
| L68 | M | taken | **What the language promises**: [the specification](docs/spec/README.md), a test for each rule and [what stays between versions](docs/adr/0083-what-stays.md) are there. Left: `--check` says what is `# Outdated since`, and [what 1.0 lacks](docs/production.md) |
| L75 | S | open | **`omg --cover` says which way an `if` went**, not only which statements ran |
| L82 | S | open | **Files imported in both branches of an `if` multiply bytecode** ([ADR 108](docs/adr/0108-an-import-runs-where-it-is-reached.md)): each file importing the next in the same way grows exponentially (18 files deep make 126 MB of bytecode; no known program does it) |
| L59 | S | open | **`udp_open` for one address only** (`connect`), so that the system keeps others out. `tools/names/real.omg` then uses it |
| L24 | S | mostly finished | **`omg` through C takes `gcc -O1` 311 seconds**, because of a few very large functions. Matters to every system that has no binary of its own. Not measured again since large tables became data |
| L38 | S | mostly finished | **A profiler that sees into shared libraries.** The other half, workers on Windows, is there |
| L31 | S | open | **Dead keys in windows of the runtime.** On other X servers `´` and `e` make `e` in a program that uses `window_open`. Windows of the toolkit have them, and so does everything on the desktop of OMG |
| L33 | S | finished for gdb on Windows and lldb on macOS | **Lines for the runtime's own procs** in debug information. Visual Studio's debugger reads another format and was not tried |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K63 | S | open | **What is left of checking disks**: the installer's "Repair" repairs damaged files by itself. When a disk takes no writes from the start, nobody can log in or switch off: `init` can then make directories in memory (`mount -t tmpfs`, finished) for `/run` and `/tmp`, see [the handover](docs/handoff/disks-and-devices.md#checking-and-repairing-a-disk-k58). The desktop says when a disk should be checked |
| K51 | S | open, after K52 | **Load, beside Linux, what is left**: fio and pgbench on OMG OS and on Linux in the same machine. stress-ng is done ([how](docs/handoff/kernel.md#how-to-test)) |
| K52 | M | open | **Calls that Linux has and OMG OS not, what is left**: `io_uring`, seccomp filters that ask another program, `clone` with `CLONE_VM` alone, `/proc/N/pagemap`, and small ones ([list](docs/handoff/kernel.md#what-comes-next-in-this-order)). Commands for attributes (`getfattr`, `setfattr`, `cp -a`, `tar`) need calls that the language does not have, and so do programs of ours that could use Landlock (the document viewer, the film player) |
| K48 | M | waits for a notebook | **Longer on the battery.** Deep idle states, the processor's speed and the brightness of the screen are done, with imitated hardware only ([ADR 58](docs/adr/0058-how-deeply-a-processor-sleeps.md), [power](tools/power/README.md)). Left is what a real notebook says: `admin omg-power compare` with the cable out, eight minutes, and whether its keys and its screen do it; then `_DSM` of the device LPS0. [The first laptop](docs/handoff/disks-and-devices.md#the-first-laptop) lost 6% of its battery in 8 minutes in which it did next to nothing |
| K40 | L | open; reading (those of Macs came last), and writing to NTFS and ext4, are finished | **Disks of other systems**: those of Windows (NTFS, BitLocker) and with ext4, ext3 and ext2 can be changed ([ADR 48](docs/adr/0048-writing-to-disks-of-windows.md), [ADR 52](docs/adr/0052-writing-to-disks-of-linux.md)), tried with no disk of a person. btrfs is read as Linux would after a crash, and on several disks (RAID0, 1, 10, 5, 6). Disks of Macs can be read (K64): APFS, HFS+, FileVault 2 from before APFS, older states and Time Machine. Left: writing to btrfs, XFS and to disks of Macs. Dropped: unlocking BitLocker with the chip in the computer, which gives the key only to the Windows that it was made for |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K50 | M | open | **Wi-Fi, faster and with more chips.** Intel's cards up to the AX211 do 802.11n and 802.11ac, sleep between beacons on the battery and do the cipher themselves; all but the 9461 were only imitated. Next: what the real 9461 says (its speed, and what saving power is worth: [what to look for](docs/handoff/network.md)); a real card with two antennas; 802.11ax, and 6 GHz with it; 802.11n for the MT7601U (54 Mbit/s at most), RTL8188EU, AR9271 or MT7612U, Intel's BE200 ([decision](docs/adr/0037-wifi-as-a-program.md)) |
| D2 | S | the driver and its settings are finished | **Touchpads on I2C**, which most notebooks have ([guide](tools/touchpad/README.md)). One real one works, an ELAN1200. Each user has settings for it, and two fingers also scroll to the sides, which nobody has tried on a real one. Then: controllers of other makers, touch screens |
| D3 | M | taken | **What is left of USB and VMD**: sound, microphones and webcams work on controllers from before xHCI too, tried with imitated devices. Recording works with imitated devices (HD Audio and USB, `record`, the sound server); it needs somebody with a real microphone. The settings have a page for microphones, and the bar a sign while somebody records or uses a camera. Disks behind Intel's VMD have a driver (`tools/os/kernel/vmd.omg`) that only an imitated one has tried: it needs a report from a real computer. Webcams on USB have a driver, a command and a window for photos ([guide](tools/camera/README.md)); it needs a real one, then recording films with sound. A window that records sound is missing. A sound card on UHCI that sets its own pace missed one packet, 1 ms, on a busy machine: how `old_iso.omg` chooses the first frame |
| D8 | L | open | **Bluetooth**, the last part of the first laptop without a driver. Keyboards, mice and headphones work with imitated adapters and with Google's Bumble ([guide](tools/bluetooth/README.md)), with a page in the settings; they need somebody with a real adapter. Missing: microphones of headsets, and the files for adapters of other makers than Intel |
| D7 | M | open | **Old printers and scanners that need a driver**: most that only scan and have only USB. Somebody needs one to try. And printers that want a password: a job waits when nobody is there to ask ([printing](tools/print/README.md#limits)) |

## Desktop

Ordinary programs, compiled like any other, that run on Linux and on
OMG OS ([ADR 4](docs/adr/0004-the-desktop-is-programs.md)). None of this
waits for the kernel, except where it says so. Every item comes with a
suite that runs without a screen: it opens the program on the window
server, types and clicks, and compares pictures.

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| G41 | M | open | **What the Game Boy emulators still lack**: the exact timing of the Advance's cartridges (232 of mGBA's checks fail, mGBA itself fails 252), two rare cartridges, infrared ([list](tools/gb/ACCURACY.md)) |
| G49 | M | open | **The handheld**: read the logs of the last version once it was played (sleep, battery, the USB socket); if its own kernel uses more asleep than Linux, stop the card's controller when idle; game pads and network cards on USB on ARM; a lower clock while a game needs little, with values from Linux's table only ([handheld](docs/handoff/handheld.md)) |
| G61 | M | open | **PDF documents, what is left**: keys on cards and sticks for signing (they speak PKCS #15 or PIV over CCID; needs a reader driver), lists of authorities that vouch for people ([documents](docs/handoff/desktop-and-commands.md)) |
| G54 | M | open | **Films, what is left**: interlaced films without combs at moving edges; sound in DTS; VP8 and H.265 on several processors; program streams (`.mpg`, `.vob`), H.265 in `.ts` files, MPEG-2 in 4:2:2, teletext; `.mp2` files in the music player; AAC that was in 5.1 for a while stays at 41 % of its loudness when it is stereo again (`tools/audio/packets.omg` chooses once how to mix); a `.mpg`, or a `.ts` with nothing to play, is said not to look like an MP4 file (`tools/video/mp4.omg`); a cut of up to a minute or two is only noticed when a recording gets there ([media](docs/handoff/media.md)). The high tones of HE-AAC are there, and in no build by default ([ADR 69](docs/adr/0069-the-high-tones-of-he-aac-are-left-out-of-builds.md)) |
| G70 | M | open | **What the word processor still lacks** ([limits](tools/apps/writer/README.md#limits)): checking of spelling (begun: dictionaries of Hunspell are read and words suggested, without a window or tests; not in the repository yet), drawings and charts kept, cropping in the window, a limit for pictures that stay in memory as pixels; one look at its files in Word (needs somebody who has it) |
| G71 | M | open | **What the spreadsheet still lacks** ([limits](tools/apps/sheets/README.md)), most frequent in other people's files first: pictures, charts, rules for what can be typed, pivot tables, `LET` and `LAMBDA`, looks when cells are copied between two windows. Smaller: rows with something in all 16,384 columns are slow, and more than 5,000 pages are cut off when printing without a word. Rules that look at 200,000 cells stop the window for two seconds at each value that is typed, and some functions with huge arguments for minutes. One look at its files in Excel (needs somebody who has it) |
| G72 | M | open | **What stops somebody who comes from Windows or a Mac**, from ten minutes with the system in QEMU: a stick that is plugged in shows nothing (a phone does), and "Eject" is only in the menu of the right button; the desktop is empty, nothing is pinned, and nobody says that the circle is the list of programs; no folders in a new home; "Software" has no source to add; nobody asks for the time zone; the launcher is one list by the alphabet; a wired network is not in the bar; Films, Documents and Pictures open empty without a button "Open…"; "Open with" lists all programs |
| G68 | L | begun, on a branch | **A program for presentations**: `.pptx` and `.odp` are read and drawn, `.pptx` is written, with tests. There is no window yet, and `.odp` cannot be written ([where it lies](docs/HANDOFF.md#what-is-not-on-main)) |
| G69 | M | open | **What calendar and contacts still lack**: other guests for one time of a repeating event only; a task as part of another in the window (it is kept); "Find a time…" looks at the first time of a series only and knows no rooms; published calendars that want a password (refused now); an event with more than 2,000 times in a month is cut off there, which "Find a time…" does not say. Google needs OAuth 2 (P2) |
| G65 | S | mostly finished | **Mail, what is left** ([mail](tools/mail/README.md#what-is-not-there)): looking for keys at the servers of an address (WKD), whether a certificate was taken back, invitations that are signed |
| G67 | M | open | **Reading scans, what is left** ([guide](tools/ocr/README.md)): pale or noisy pages take 5 to 20 seconds; the order of what is read on magazine pages with photos; copying the words of a photo in Pictures; TIFF. Handwriting and lines from top to bottom need other networks. A person for each language, and a real scanner |
| G27 | S | mostly finished | **`lex`, `yacc` and `m4`**, if somebody misses them |

## Installing

Only I9 is open, and needs a person (above).

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T29 | M | taken | **`Intl` for scripts**, half done on the branch `claude/project-thread-2auooj`, whose guide says what is missing ([browser](docs/handoff/browser.md)). Without it nodejs.org and archive.org stop |
| T30 | S | taken | **Several requests at once.** A page with 50 pictures waits for each |
| T31 | M | taken | **What else pages ask for**: workers, animations, `BigInt`, HTTP/2 |
| T43 | M | open | **What writing on pages still lacks** ([browser](docs/handoff/browser.md)): copying and pasting with the look of the text (`harmless()` in writing.omg first has to look at `style`, forms and `use` in SVG); `document.designMode`; `plaintext-only` for Ctrl+B and Enter; input methods: a line under text that is not finished, and `compositionend` when a script takes the keyboard away; speed: a new look for 1,000 separate pieces takes 2 s, and a page with 2,000 elements inside of one another does not end laying out; CKEditor 4 refuses the browser's name |
| T41 | M | open | **What an element of a page costs.** A box of the layout is a dict with 34 fields and more, 1.6 KB, and there is one for nearly every element. Dicts that share their keys (in the runtime, an L item) would halve that. Where the memory goes, step by step, and how to measure it: [browser](docs/handoff/browser.md). And the HTML standard is laid out again and again while its scripts run, 15 s each time: the cause was not looked for |
