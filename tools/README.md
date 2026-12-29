# OMG tools

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

A bunch of command-line utilities **written in OMG itself**.

Each tool is a standalone `.omg` script in this directory; together they
demonstrate that OMG handles real tasks. They use the language's strings, 
lists, dicts, file I/O (text and binary), imports, closures and more.

## Layout

```
tools/
├── unix/        the commands of OMG OS: ls, cat, cp, grep, sort, find, sed, awk and many more
├── *.omg        json, base64, tmpl, md2html, nano.omg (the terminal editor)
├── dev/         tools for working on OMG code: omg-fmt, omg-bundle, omg-deps, mkfields, http-bench
├── lsp/         omg-lsp: tells editors what is wrong in a program, and what its names mean
├── pkg/         omg-pkg: packages for projects, programs to install, and sources of both
├── db/          omgdb, a small SQL database
├── site/        a static-site generator, an HTTP server, an example web app and a sample site
├── video/       an MP4 reader, an H.264 decoder and a video player
├── desktop/     the OMG desktop: its window server, the shell with bar, launcher and messages, a screen reader
├── speech/      a voice that reads aloud in eighteen languages, and `omg-say`
├── braille/     texts in Braille in 19 languages and back, and Braille displays
├── typing/      input methods: Chinese, Japanese, Korean, Vietnamese, Amharic; emoji by their names
├── lang/        the desktop in 19 languages: texts, dates, numbers, and how to add one
├── browser/     a web browser: HTTP, TLS, HTML, CSS, layout, fonts, pictures
├── draw/        the drawing library: fonts, shapes, pictures, and the fonts that come with OMG
├── ui/          the toolkit: buttons, text fields, lists, menus, dialogs, and a gallery of them
├── apps/        desktop applications: a text editor, a terminal, a system monitor, a log viewer, what takes room on a disk, a picture viewer, a calculator, a word processor, a spreadsheet, a calendar, contacts, installing programs
├── backup/      omg-backup: older versions of files on a USB stick
├── sheet/       books of sheets without a window: cells, formulas, .xlsx, .ods and .csv
├── print/       printing: lp and its friends, a window that shows the pages, a queue
├── mail/        a mail program with a window, and the command mail
├── calendar/    events and address books: formats, repetitions, CalDAV and CardDAV servers, reminders, and the command omg-agenda
├── keys/        omg-keys: passwords that programs keep, encrypted
├── folders/     folders of other computers (SFTP, SMB) as if they were on this one
├── shell/       a command shell: pipes, jobs, history, completion
├── gb/          OMG Boy: Game Boy (DMG), Game Boy Color (GBC), and Game Boy Advance (GBA) emulator
├── os/          OMG-OS 2.0: bare-metal 64-bit x86-64 bootable operating system
├── rg35xxsp/    OMG-OS Handheld Edition: native ARM64 SDL2 OS + OMG Boy + boot splash for Anbernic RG35XXSP
├── doom/        OMG-DOOM (Neon Citadel): 3D textured raycaster FPS engine with OOP entities & synth-metal audio
├── pulse/       Pulse: full-stack web framework (router, Jinja SSR templates, ORM, JWT auth, OpenAPI /docs, TestClient)
├── vi/          the editor vi, also as ex and view
├── cron/        things that are done at set times: the service behind `crontab` and `at`
├── init/        the first program of OMG OS, which starts the others, and the `service` command
├── power/       omg-power: battery, cable, lid, power button and sleep on OMG OS
├── lib/         modules the tools import: lib.omg (helpers), http.omg (the HTTP server library), inflate.omg and deflate.omg (gzip and zlib, by way of `std/`), keep.omg (names and values on disk that several running programs share), big.omg (whole numbers of any size), ed25519.omg (signatures), utf8.omg
└── test-all.omg runs every tool once and reports pass or fail
```

## Running

```sh
omg tools/<dir>/<tool>.omg <args...>
```

For example:

```sh
omg tools/unix/wc.omg examples/hello_world.omg examples/prime_sieve.omg
omg tools/unix/grep.omg "proc " examples/higher_order.omg
omg tools/unix/hex.omg bin/omg | head
```

## Path handling

Relative paths in command-line arguments resolve against your **shell's
current working directory**, the same way `wc`, `cat`, `python`, etc.
behave. The script's location on disk is irrelevant for runtime file I/O.

```sh
$ cd ~
$ omg ~/workspace/omglang/tools/unix/wc.omg notes.txt
   ←     # reads ~/notes.txt
```

(`import` paths still resolve relative to the importing source file —
that's a *compile-time* path concern, not a runtime one.)

## The tools

### Text utilities

| Tool        | Approx. Unix equivalent | What it does |
|-------------|-------------------------|--------------|
| `unix/`     | coreutils, findutils, diffutils, `sed`, `awk`, `grep` | The usual commands with the options people use. [unix/README.md](unix/README.md) has the list. |

### Format and conversion

| Tool          | Approx. Unix equivalent | What it does |
|---------------|-------------------------|--------------|
| `tmpl.omg`    | `envsubst` / `m4 -P`    | Render a `{{name}}` template using values from a `key=value` data file. |
| `base64.omg`  | `base64`                | Encode binary files to base64 text, or decode base64 text to binary. Streams output to a file in decode mode (no in-memory byte list). |
| `json.omg`    | `jq -c` / `jq .`        | Pretty-print or `--minify` a JSON file. Operates on the token stream, so it preserves exact number formatting (including arbitrary-precision decimals and exponents). |
| `md2html.omg` | `pandoc -f md -t html`  | Convert a useful subset of Markdown to HTML: ATX headers, paragraphs, ` ``` ` fenced code blocks, `**bold**` / `*italic*` / `` `code` ``, `[text](url)` links, ordered/unordered lists, horizontal rules. HTML-escapes `< > & "`. |

### OMG dev tools (dogfooding)

| Tool             | What it does |
|------------------|--------------|
| `dev/omg-fmt.omg`    | Formatter: the same as `omg --fmt`, but to another file or the screen, and also for a text that is no program yet. The work is done in `src/format.omg`. |
| `dev/omg-bundle.omg` | Inlines `import` statements into a single self-contained `.omg` file. Top-level names from each imported module are mangled to `__alias__name` (including inside `f"..."` interpolations) and exposed via a `freeze({ ... })` namespace dict; calls like `math.is_prime(97)` continue to work because the dict holds first-class closures. |
| `dev/omg-deps.omg`   | Prints the import graph of an OMG program as an indented tree, also into the packages of a project. Detects cycles, marks unreadable files. |
| `lsp/lsp.omg` | `omg-lsp`, a language server for any editor that knows the Language Server Protocol: problems while typing, completion, words about names, declarations and uses, new names, formatting. [`lsp/README.md`](lsp/README.md) says how to tell yours about it. |
| `pkg/pkg.omg` | `omg-pkg`: fetches the packages that a project names in `omg.toml`, chooses their versions, keeps them in `omg.lock`, builds and installs programs, and runs the signed directories that packages come from. Packages can also be Git repositories, or come from a public list. The guide is [`docs/13-packages.md`](../docs/13-packages.md). |
| `pkg/index.omg` | `omg-index`: for whoever keeps a public list of packages. Checks what people send, and signs it. The guide is [`docs/14-keeping-a-list.md`](../docs/14-keeping-a-list.md). |
| `dev/mkfields.omg`   | Writes `std/tls/fields/*.omg`, the arithmetic of the curves P-256, P-384 and P-521 and of RSA: long procs without loops or calls, with an account of how large each number can get. `omg tools/dev/mkfields.omg std/tls/fields`. |
| `dev/http-bench.omg` | A load generator for HTTP servers (`-c` connections, `-n` requests or `-t` seconds): requests a second, failures, and how long answers took. A non-blocking client in one loop around `tcp_poll`. |

### Advanced

Larger, demo-quality programs that compose the smaller tools.

| Tool                  | What it does |
|-----------------------|--------------|
| `site/ssg.omg`    | Static site generator. Walks `<site>/content/`, parses front-matter, converts each markdown file via `md2html.omg`, applies `<site>/templates/*.html`, and writes a parallel directory tree to `<site>/out/`. The folder is itself an example site: `omg tools/site/ssg.omg tools/site` builds [`site/content/`](site/content/) with [`site/templates/`](site/templates/). |
| `lib/http.omg`    | An HTTP/1.1 server library: one loop serving every connection at once, with routes, static files (ranges, caching headers), keep-alive, limits and timeouts, answers that come later or in pieces, and a clean stop on Ctrl-C. About 45,000 requests a second when built. See [`docs/09-http-server.md`](../docs/09-http-server.md). |
| `site/http_server.omg` | Serves a folder with that library: `omg tools/site/http_server.omg [webroot] [port] [--host ADDRESS] [--list] [--cache SECONDS] [--quiet]`. |
| `site/demo_app.omg` | An example application on it: a page, a collection with `GET` and `POST`, an answer that comes later, and one that arrives in pieces. |
| `db/omgdb.omg`   | A small SQL database written in OMG — a 4-KB paged on-disk format, a recursive-descent SQL parser (`CREATE` / `INSERT` / `SELECT` / `DELETE` / `DROP` with `WHERE` and `ORDER BY`), and a SQLite-style REPL with one-shot `-e` and stdin pipeline modes. See [`db/README.md`](db/README.md). |
| `video/play.omg` | A video player: `omg --build tools/video/play.omg play`, then `./play clip.mp4`. Plays the H.264 video of an MP4 file in a window, at the file's own pace; space pauses, the arrows jump, `q` quits. Three parts, each usable alone: `video/mp4.omg` reads the file's index and hands out samples, `video/h264.omg` decodes them (Baseline, Main and High profile, the same pictures as ffmpeg bit for bit), and the `window_` builtins show them. `video/mp4info.omg` describes a file and prints a checksum per picture. See [`docs/10-video.md`](../docs/10-video.md). |
| `apps/films/films.omg` | The film player for everyday use: `omg --build tools/apps/films/films.omg omg-films`, then `./omg-films holiday.mkv`. MP4, MOV, Matroska and WebM files and recordings of television and camcorders with H.264, MPEG-2, VP8, VP9 and AV1 pictures, eight kinds of sound, chapters, subtitles in the film and beside it, also those of DVD, Blu-ray and television, a time line, all of the screen. See [`apps/films/README.md`](apps/films/README.md). |
| `browser/browser.omg` | A web browser: `omg --build tools/browser/browser.omg browser`, then `./browser https://example.com`. Fetches pages over HTTP and HTTPS, lays out their HTML and CSS, draws them with the system's fonts, shows PNG, JPEG and GIF pictures, follows links, goes back and forward, and sends forms; `--screenshot out.png` saves a picture of the page without opening a window. It runs the scripts of pages in a JavaScript engine of its own (`--no-js` turns that off); `tools/browser/js/run.omg` is that engine alone, a program that runs script files. Its parts can be imported alone: `tls.omg` (a TLS 1.3 and 1.2 client), `x509.omg` (certificate checks), `sha.omg`, `aead.omg` and `pk.omg` (hashes, ciphers, curves and RSA), `html.omg`, `css.omg`, `layout.omg` and `js/engine.omg` (JavaScript). See [`docs/11-browser.md`](../docs/11-browser.md). |
| `draw/canvas.omg` | The drawing library, for any program with a window: text in TrueType fonts with kerning, shapes with smooth edges, shadows, pointers, PNG, JPEG, GIF and WebP pictures. Comes with free fonts, so that a window has the same pixels on every machine. See [`draw/README.md`](draw/README.md). |
| `desktop/sound/soundd.omg` | A sound server for OMG OS that also runs on Linux: plays several programs at once, each with a volume, by answering the PulseAudio commands that the `audio_` builtins send. `desktop/sound/volume.omg` lists what is playing and sets volumes. See [`desktop/sound/README.md`](desktop/sound/README.md). |
| `names/namesd.omg` | Finds the addresses behind names for all programs on OMG OS: asks name servers and remembers what they say, and finds the computers on the same network under names such as `laptop.local`, as they find this one (multicast DNS). `namesd status`, `namesd find NAME`, `namesd list`. See [`names/README.md`](names/README.md). |
| `mail/mail.omg` | A mail program (IMAP, SMTP): a window with folders, a list and the mail, windows to write in, invitations, and under the name `mail` a command for scripts. Mails lie on this computer and can be read and written without a network. Designed mails are drawn by a process without rights that gets nothing from outside. See [`mail/README.md`](mail/README.md). |
| `apps/calendar/calendar.omg`, `apps/contacts/contacts.omg` | A calendar and an address book: months, weeks, days, events that repeat, invitations, people with their pictures, `.ics` and `.vcf` files. See [`apps/calendar/README.md`](apps/calendar/README.md) and [`apps/contacts/README.md`](apps/contacts/README.md). |
| `calendar/agenda.omg` | `omg-agenda` shows and writes the same calendars in a terminal, and in the background it reminds and keeps them in step with servers (CalDAV, CardDAV). See [`calendar/README.md`](calendar/README.md). |
| `keys/keys.omg` | `omg-keys` keeps passwords for programs, encrypted with the password that somebody logs in with. See [`keys/README.md`](keys/README.md). |
| `print/print.omg` | Printing on network and USB printers without drivers (IPP): a window with the pages as they will be, and under other names the commands `lp`, `lpstat`, `cancel` and `printers`. Draws texts, pictures and PDF files itself, writes PDF, and has a queue that waits for printers that are away. See [`print/README.md`](print/README.md). |
| `ocr/ocr.omg` | `ocr`: the text in scans, photos and PDF documents that are only pictures, in 20 languages. Also makes PDFs whose words can be searched. [How it works, and how good it is](ocr/README.md) |
| `scan/scan.omg` | Scanning with network and USB scanners without drivers (eSCL): a window with the pages before they are saved, and under other names the commands `scan` and `scanners`. Writes PDF, JPEG and PNG. See [`scan/README.md`](scan/README.md). |
| `folders/folder.omg` | Folders of other computers: `omg-folder open smb://nas/photos` or `sftp://ada@nas/srv/music`, and every program can use them below `/net`. SMB 2 and 3 for Windows, Samba and boxes with disks, SFTP for computers with SSH; `--window` finds the ones on the network. Runs on Linux and OMG OS. See [`folders/README.md`](folders/README.md). |
| `ui/ui.omg` | The toolkit for programs with a window: buttons, text fields with undo and the clipboard, lists and tables, menus, dialogs, a light and a dark theme, any scale, everything from the keyboard. `ui/gallery/gallery.omg` shows all of it: `omg --build tools/ui/gallery/gallery.omg gallery`. See [`ui/README.md`](ui/README.md). |
| `desktop/server/server.omg` | The window server of the OMG desktop: `omg --build tools/desktop/server/server.omg omg-desktop`, then `./omg-desktop --window --run ./browser`. Shows the windows of OMG programs side by side, moves and resizes them, and gives them mouse, keyboard and clipboard; `--script` drives it from a file, with no screen, and `--screen` uses the one of the machine. Linux and OMG OS. See [`desktop/README.md`](desktop/README.md). |
| `desktop/shell/shell.omg` | The shell of that desktop: a bar with the open windows and a clock, a launcher that finds the installed programs, a background, messages from programs, light and dark. `./omg-desktop --window --session ./omg-shell`. `desktop/notify-send.omg` sends a message from a script. |
| `init/init.omg` | The first program of OMG OS: starts the services described in `/usr/lib/services` and `/etc/services` in order, starts them again when they crash, keeps their output in `/var/log`. `init/service.omg` is the command that shows and changes them. Can be tried on Linux with `--root DIR`. See [`init/README.md`](init/README.md). |
| `power/power.omg` | Battery, cable, lid and power button of a notebook, on OMG OS: an interpreter for the machine language in the computer's ACPI tables, the embedded controller, `/sys/class/power_supply` as on Linux. See [`power/README.md`](power/README.md). |
| `gb/omggb.omg`   | **OMG Boy** — a complete Game Boy (DMG), Game Boy Color (GBC), and Game Boy Advance (GBA) emulator with a built-in desktop GUI (`gb/ui.omg`: top menus, interactive `File > Open ROM...` / `Load GBA BIOS...` file browser, 5 clickable save-state slots, DMG palette swatches, ROM Info & Controls modals, live FPS status bar, `--no-ui` borderless mode), Sharp SM83 + ARM7TDMI (ARM + THUMB) CPUs, DMG/GBC & GBA Modes 0–5 PPU (affine rotation/scaling, OAM sprites, windows, blending), 44.1 kHz stereo PSG + GBA Direct Sound DMA audio, HLE GBA BIOS (`--bios` for real BIOS), MBC0/1/2/3+RTC/5 & GBA SRAM/Flash64/Flash128/EEPROM/RTC saves, TCP Game Link Cable for GB/GBC (`--link-host` / `--link-connect`), SM83 & ARM/THUMB assemblers (`gb/asm.omg`, `gb/gba_asm.omg`), standalone PNG screenshots (`gb/png.omg`), and bundled playable games **"STAR BOY"** (`--demo`) and **"HYPER STAR ADVANCE"** (`--demo-gba`). See [`gb/README.md`](gb/README.md). |
| `os/build_os.omg` | **OMG OS**: a 64-bit operating system for PCs. This program compiles its kernel, writes the boot loaders for BIOS and UEFI and makes a disk image for QEMU, VirtualBox or a real machine, with no C compiler, assembler or linker. The kernel runs ordinary programs built with `omg --build`, each in memory of its own. `os/build_system.omg` makes a disk with all of it: the login screen, the desktop, the applications and `omg` itself. See [`os/README.md`](os/README.md). |
| `rg35xxsp/omgos_sp.omg` | **OMG-OS Handheld Edition (Anbernic RG35XXSP)** — native ARM64 (`aarch64-linux-gnu`) handheld OS and integrated **OMG Boy** GB/GBC/GBA emulator compiled via OMG's C backend + `omg_sdl_hal.h` (SDL2 Mali-G31 fullscreen video, 44.1 kHz stereo audio, native `ANBERNIC-keys` gamepad). Features an animated cosmic boot splash screen + polyphonic C-major9 chime, a safe reversible hardware `bootlogo.bmp` installer (`OMG-OS_Boot_Logo.sh`), dual-SD (TF1 + TF2) ROM discovery, per-system SRAM/5-slot save states (`X` Quick Save / `Y` Quick Load / `Menu` Quick Menu), built-in `OMG Synth`, `OMG 3D`, `OMG Snake`, live Allwinner H700 & `axp2202-battery` telemetry, and a Docker ARM64 cross-compile + non-destructive SD deployer (`build_and_install.ps1`). See [`rg35xxsp/README.md`](rg35xxsp/README.md). |
| `shell/shell.omg` | A command shell for OMG OS that also runs on Linux: the language of `sh`, line editing, history, completion and background jobs. Its answers are compared with those of dash and bash. See [`shell/README.md`](shell/README.md). |
| `doom/omgdoom.omg` | **OMG-DOOM: Neon Citadel** — a full real-time 3D textured First-Person Shooter engine in 100% pure OMG (`1,310 FPS` built to zero-dependency native x86-64 machine code!). Features 9 procedural `64×64` textures, perspective floor & ceiling casting, recessed sliding blast doors, dynamic flickering torch & muzzle-flash lighting, z-buffered `32×32` animated 3D sprites (**Hell Imp**, **Cyber-Drone**, **Shogun Oni Boss**), 3 animated weapons (**Plasma Katana**, **Pulse Pistol**, **Hellfire Super-Shotgun**), a first-class OOP world across 3 handcrafted 20×20 levels, beveled DOOM HUD + toggleable minimap, real-time 22.05 kHz stereo E1M1-inspired cyber-metal soundtrack + 10 combat SFX, `--bench N`, and `--screenshot out.ppm`. See [`doom/README.md`](doom/README.md). |
| `pulse/pulse.omg` | **Pulse** — a complete, batteries-included full-stack web framework in 100% pure OMG built on `tools/lib/http.omg` and `std/`. Includes fluent `Context`, OOP `HttpError` hierarchy + 422 schema validation, typed `:id<int>`/`:val<float>`/`*rest` `Router` + mountable sub-routers + onion middleware, Jinja-style SSR `TemplateEngine` (`extends`/`block`/`super()`/`include`/`for`/`if`/22+ filters/auto-XSS escaping), atomic disk-backed `Database` + fluent `Query` + ActiveRecord `Model`, RFC 7519 HS256 JWT + salted SHA-256 passwords + signed cookie sessions, 8 production middlewares (`logger`, `request_id`, `cors`, `security_headers`, `rate_limit`, `session`, `bearer_auth`, `static_files`), auto-generated OpenAPI 3.0.3 `/openapi.json` & zero-CDN interactive `/docs` explorer, zero-socket `TestClient` with Cookie Jar, full-stack **Pulse Board** demo (`pulse/demo_app.omg`), and `bin/omg --test tools/pulse` (`119/119` assertions). See [`pulse/README.md`](pulse/README.md). |
| `nano.omg`       | **OMG nano** — a nano-shaped terminal editor with a sidebar file browser. Open a file directly or hand it a directory and it drops you into the sidebar to pick one. Editor side: scrollable buffer, save / quit, cut / paste lines (kill-chain semantics), forward search, go-to-line, syntax highlighting for `.omg`. Sidebar side: arrow / vi-style navigation, Enter to descend or open, Backspace for parent dir. `^B` toggles sidebar visibility, `^T` swaps focus between panes. Terminal size detected via `stty size`. AOT-compile for crispest input. |

### Shared helpers

`lib/lib.omg` collects helpers shared between the tools:

- `split_lines(text)` (linear-time using `str_find` + `append`), `contains(haystack, needle)` (via `str_find`)
- `sort_strings(xs)` — in-place insertion sort
- `trim(s)`, `starts_with(s, prefix)`
- `hex_pad(n, width)`, `printable(byte)`, `parse_int(s)`
- `is_ident_start(c)`, `is_ident_char(c)` — used by `omg-bundle`/`omg-deps`
- `path_split(p)` — split into `[dir, base]`
- `list_contains(xs, word)` — exact membership

Most tools import it as `lib`.

## Verifying parity

These tools should match their Unix counterparts on simple inputs:

```sh
$ omg tools/unix/wc.omg examples/maze_solver.omg | awk '{print $1, $2, $3}'
105 378 2348
$ wc -l -w -m examples/maze_solver.omg | awk '{print $1, $2, $3}'
105 378 2348
```

```sh
$ printf 'ccc\naaa\nbbb\naaa\n' > /tmp/x && omg tools/unix/sort.omg /tmp/x
aaa
aaa
bbb
ccc
$ sort /tmp/x
aaa
aaa
bbb
ccc
```

`base64.omg` round-trips byte-for-byte:

```sh
$ omg --compile src/compiler.omg /tmp/c.omgb      # any binary file will do
$ omg tools/base64.omg encode /tmp/c.omgb /tmp/c.b64
$ omg tools/base64.omg decode /tmp/c.b64 /tmp/c.bin
$ cmp /tmp/c.omgb /tmp/c.bin && echo OK
OK
```

`omg-bundle.omg` produces a single-file program with identical behaviour:

```sh
$ omg tools/dev/omg-bundle.omg examples/import_modules.omg /tmp/bundled.omg
$ diff <(omg /tmp/bundled.omg) <(omg examples/import_modules.omg) && echo OK
OK
```

## Performance notes

These are demos rather than heavily tuned utilities, though they use
in-place `append()`, `str_find()`, and linear-time `list_join()` to
avoid quadratic string and list copying:

- All text and format utilities (`hex.omg`, `base64.omg`, `json.omg`,
  `md2html.omg`, `tmpl.omg`, `omg-bundle.omg`, `ssg.omg`)
  accumulate output pieces in a list and join them in linear time with
  `list_join()`. `base64.omg` decode mode streams directly to disk.
- `sort.omg` uses in-place insertion sort: `O(N²)` comparisons and swaps.
  Quick for hundreds or a few thousand lines; slow for tens of thousands.

<!-- {% endraw %} -->
