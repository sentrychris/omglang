# Backlog

Work to do, most valuable first within each lane. An item is meant to
fit one thread of work and one or a few pull requests. The order comes
from what blocks other work, then from what hurts users most.
[ROADMAP.md](ROADMAP.md) says where it all leads.

**Lanes.** Items in different lanes can run at the same time. Items in
one lane touch the same files, so they run one after another.

| Lane | Touches | Rule |
| ---- | ------- | ---- |
| L, language | `src/`, `bin/`, `std/`, `vscode/` | One thread at a time: `bin/` is a committed binary and two rebuilds cannot be merged ([ADR 3](docs/adr/0003-one-writer-for-src-and-bin.md)) |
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
more detail than fits here. About a dozen agents work on this list at once;
what they had taken on 2026-12-29 says so.

## Next

What is being done in each lane, and what to take if nobody has it:

| Lane | Being done | Free, and why it comes first |
| ---- | ---------- | ---------------------------- |
| L | L51, L52, L53, and L22 with them | Nothing: all changes to `src/` go through one thread, which rebuilds `bin/` for the others |
| K | K52, then K51; disks of Macs (K64) | K63: what is left of checking disks |
| D | Wi-Fi (K50), Bluetooth (D8) | K27 and T9, with a real PC: 2.5 Gbit/s network cards, and saying which machines work |
| G | G49, G54, G62, G66, G67, G68 | G61, G65, G69 and G70: what PDF documents, mail, the calendar and the word processor still lack |
| I | | I9 needs a person: no update can be published without a key |
| T | T29, T30, T31, T40 | T39 |

**Numbers.** New items take the next free one: L60, K67, D9, G72, I14, T40, P3.
Those below them that are not in this list are given out. New decisions: 73, or
the next free one when the pull request goes in.

## What only a person can do

| Item | What |
| ---- | ---- |
| T9 | **Say which hardware works.** So far [one laptop](docs/handoff/disks-and-devices.md#the-first-laptop). Start OMG OS from [a stick](tools/os/stick/README.md), which writes nothing to the computer, and keep the report it makes. Then a page of machines, filled in only by people who tried them |
| K27 | **Cards of real machines.** Drivers for Realtek's RTL8168 family, Intel's from the 82574 to the I210 and I350, adapters and phones on USB (ECM, NCM, RNDIS), Wi-Fi sticks with the MT7601U, and Intel's Wireless-AC 9461 to 9560 inside of notebooks. QEMU has one card of each wired family, the Wi-Fi chips were only imitated, except for one 9461 that has joined two networks ([how to read its log](tools/wifi/README.md#how-a-try-went)). [The README](tools/os/README.md) lists what nobody has tried. Not there: 2.5 Gbit/s, other Wi-Fi chips |
| K29 | **A review of its security by somebody else.** Passwords, the login service, `admin`, the checks on system calls, and all cryptography (TLS, SSH, SMB, WPA, LUKS2, packages) were attacked only by those who wrote them and by another thread of this project |
| I9 | **Who signs updates.** The key of the project has to be made and kept by a person. With it, updates from the network and a job that makes them |
| G47 | **Readers for 18 languages, and users of the screen reader.** No native speaker has read the translations, heard the voices or written with the input methods; nobody blind has used the reader, and no real Braille display was plugged in |
| P1 | **A name at pool.ntp.org.** Its time servers want an application from whoever gives out a system ([network](docs/handoff/network.md)). Until then OMG OS asks another server |
| P2 | **Mail from Microsoft, and from Google without an app password.** Their servers want a program that somebody has registered with them (OAuth 2), which needs an account and saying yes to their terms. Without it Outlook.com and Hotmail do not work in [Mail](tools/mail/README.md), and Google only with an app password |

## Language

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| L51 | M | taken | **A debugger for OMG programs**: stops, steps, what calls what, and what is in the variables; for the terminal, and for editors |
| L52 | M | taken | **Faster compiled programs**, each step measured with the programs in `benchmarks/` |
| L53 | M | taken | **Mistakes in the compiler**: programs made at random have to do the same on the VM and in all three back ends |
| L57 | S | open; written | **What `omg-lsp` lacks**: tried on Windows, its help page in the other languages, and the VS Code extension using it in place of the server of its own |
| L59 | S | open | **`udp_open` for one address only** (`connect`), so that the system keeps others out. `tools/names/real.omg` then uses it |
| L22 | S | taken | **Memory after a caught error, in C builds.** Machine code gives everything back. Through C the variables of the procs that were left stay in memory: 111 to 1,081 bytes for each error. A trial with `__attribute__((cleanup))`, `-fexceptions` and `_Unwind_ForcedUnwind` works with gcc and clang, not with MinGW. It costs 5 µs for an error instead of 0.16, and clang takes 160 s for `omg` instead of 130 |
| L24 | S | mostly finished | **`omg` through C takes `gcc -O1` 311 seconds**, because of a few very large functions. Matters to every system that has no binary of its own. Not measured again since large tables became data |
| L31 | S | open | **Dead keys in windows of the runtime.** On other X servers `´` and `e` make `e` in a program that uses `window_open`. Windows of the toolkit have them, and so does everything on the desktop of OMG |
| L33 | S | Windows is finished, for gdb | **Debug information for macOS**, and lines for the runtime's own procs. Visual Studio's debugger reads another format and was not tried |
| L38 | S | open | **Workers on Windows**, where a program cannot be copied: a new one that is given its work. And a profiler that sees into shared libraries |

## OMG OS

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K63 | S | open | **What is left of checking disks**: the installer's "Repair" repairs damaged files by itself. When a disk takes no writes from the start, nobody can log in or switch off: `init` can then make directories in memory (`mount -t tmpfs`, finished) for `/run` and `/tmp`, see [the handover](docs/handoff/disks-and-devices.md#checking-and-repairing-a-disk-k58). The desktop says when a disk should be checked |
| K51 | S | open, after K52 | **Load, beside Linux, what is left**: fio and pgbench on OMG OS and on Linux in the same machine. stress-ng is done ([how](docs/handoff/kernel.md#how-to-test)) |
| K52 | M | taken | **Calls that Linux has and OMG OS not**: a few small ones ([list](docs/handoff/kernel.md#what-comes-next-in-this-order)), extended attributes and times of reading (both written), `io_uring`, landlock, `rseq`, `name_to_handle_at`, seccomp filters that ask another program. What programs have used, `/proc`, `/sys`, holes in files, sealed files, `splice`, terminals and locks that lend priority are done |
| K48 | M | waits for a notebook | **Longer on the battery.** Deep idle states, the processor's speed and the brightness of the screen are done, with imitated hardware only ([ADR 58](docs/adr/0058-how-deeply-a-processor-sleeps.md), [power](tools/power/README.md)). Left is what a real notebook says: `admin omg-power compare` with the cable out, eight minutes, and whether its keys and its screen do it; then `_DSM` of the device LPS0. [The first laptop](docs/handoff/disks-and-devices.md#the-first-laptop) lost 6% of its battery in 8 minutes in which it did next to nothing |
| K40 | L | open; reading (those of Macs came last), and writing to NTFS and ext4, are finished | **Disks of other systems**: those of Windows (NTFS, BitLocker) and with ext4, ext3 and ext2 can be changed ([ADR 48](docs/adr/0048-writing-to-disks-of-windows.md), [ADR 52](docs/adr/0052-writing-to-disks-of-linux.md)), tried with no disk of a person. btrfs is read as Linux would after a crash, and on several disks (RAID0, 1, 10, 5, 6). Disks of Macs can be read (K64): APFS, HFS+, FileVault 2 from before APFS, older states and Time Machine. Left: writing to btrfs, XFS and to disks of Macs. Dropped: unlocking BitLocker with the chip in the computer, which gives the key only to the Windows that it was made for |

### Drivers

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| K50 | M | open; two kinds of chips are finished | **Wi-Fi, faster and with more chips.** Intel's cards do 802.11n and 802.11ac (up to 433 Mbit/s in the air), sleep between beacons on the battery and do the cipher themselves, so far only with an imitated card: see how fast the real one is, and whether its battery lasts longer. Then 802.11n for the MT7601U (54 Mbit/s at most), RTL8188EU, AR9271 or MT7612U ([decision](docs/adr/0037-wifi-as-a-program.md)) |
| D2 | S | the driver and its settings are finished | **Touchpads on I2C**, which most notebooks have ([guide](tools/touchpad/README.md)). One real one works, an ELAN1200. Each user has settings for it, and two fingers also scroll to the sides, which nobody has tried on a real one. Then: controllers of other makers, touch screens |
| D3 | M | taken | **What is left of USB and VMD**: sound, microphones and webcams work on controllers from before xHCI too, tried with imitated devices. Recording works with imitated devices (HD Audio and USB, `record`, the sound server); it needs somebody with a real microphone. The settings have a page for microphones, and the bar a sign while somebody records or uses a camera. Disks behind Intel's VMD have a driver (`tools/os/kernel/vmd.omg`) that only an imitated one has tried: it needs a report from a real computer. Webcams on USB have a driver, a command and a window for photos ([guide](tools/camera/README.md)); it needs a real one, then recording films with sound. A window that records sound is missing |
| D8 | L | taken | **Bluetooth**, the last part of the first laptop without a driver. Keyboards and mice work with imitated adapters and with Google's Bumble ([guide](tools/bluetooth/README.md)), with a page in the settings; they need somebody with a real adapter. Missing: headphones, and the files for adapters of other makers than Intel |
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
| G49 | M | taken | **The handheld**: what its sleep costs of the battery, from the log of the real one; its own kernel as the normal start once it has run for hours; on ARM no USB ([handheld](docs/handoff/handheld.md)) |
| G61 | M | open | **PDF documents, what is left**: keys on cards and sticks for signing (they speak PKCS #15 or PIV over CCID; needs a reader driver), lists of authorities that vouch for people ([documents](docs/handoff/desktop-and-commands.md)) |
| G54 | M | taken | **Films, what is left**: files of camcorders and television (`.mts`, `.ts`) with H.264 that is interlaced, and MPEG-2; subtitles of television (DVB); sound in DTS; VP8 and H.265 on several processors ([media](docs/handoff/media.md)). The high tones of HE-AAC are there, and in no build by default ([ADR 69](docs/adr/0069-the-high-tones-of-he-aac-are-left-out-of-builds.md)) |
| G62 | L | taken | **A spreadsheet**: formulas, and CSV, `.xlsx` and `.ods` read and written |
| G70 | M | open | **What the word processor still lacks** ([limits](tools/apps/writer/README.md#limits)): checking of spelling, comments, suggested changes, drawings and charts kept, cropping in the window; one look at its files in Word (needs somebody who has it) |
| G69 | M | open | **What calendar and contacts still lack**: tasks (`VTODO` is kept and not shown), reminders of birthdays, printing a calendar, the free times of others, other guests for one time of a repeating event only. Google needs OAuth 2 (P2) |
| G66 | L | taken | **An editor for programs**: projects, completion, mistakes while one types, and the debugger (L51) in it |
| G65 | S | mostly finished | **Mail, what is left** ([mail](tools/mail/README.md#what-is-not-there)): looking for keys at the servers of an address (WKD), whether a certificate was taken back, invitations that are signed |
| G67 | M | taken | **Reading the words in scanned pages**, so that PDF documents and pictures from the scanner can be searched and copied from |
| G27 | S | mostly finished | **`lex`, `yacc` and `m4`**, if somebody misses them |

## Installing

Only I9 is open, and needs a person (above).

## Tests and tooling

| Item | Size | State | What, and when it is done |
| ---- | ---- | ----- | ------------------------- |
| T29 | M | taken | **`Intl` for scripts**, half done on the branch `claude/project-thread-2auooj`, whose guide says what is missing ([browser](docs/handoff/browser.md)). Without it nodejs.org and archive.org stop |
| T30 | S | taken | **Several requests at once.** A page with 50 pictures waits for each |
| T31 | M | taken | **What else pages ask for**: workers, animations, `BigInt`, HTTP/2 |
| T39 | S | open | **A limit for the memory of a page's process** in the browser: a page can have as much as the computer gives ([browser](docs/handoff/browser.md)) |
| T40 | M | taken | **Typing on pages where they can be written on** (`contenteditable`, `designMode`): the caret in rich text, `beforeinput` and `input`, `execCommand` as Chromium does it. The editors of mail and of blogs (CKEditor, TinyMCE) start and carry out their commands since scripts reach into frames, but nobody can type in them. Done when a user at a window writes, corrects and formats a text in both, as in Chromium |
