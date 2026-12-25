# OMG tools

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

A bunch of command-line utilities **written in OMG itself**.

Each tool is a standalone `.omg` script in this directory; together they
demonstrate that OMG handles real tasks. They use the language's strings, 
lists, dicts, file I/O (text and binary), imports, closures and more.

## Layout

```
tools/
├── unix/        wc, grep, sort, uniq, head, tail, hex
├── *.omg        json, base64, tmpl, md2html, nano.omg (the terminal editor)
├── dev/         tools for working on OMG code: omg-fmt, omg-bundle, omg-deps, http-bench
├── db/          omgdb, a small SQL database
├── site/        a static-site generator, an HTTP server, an example web app and a sample site
├── video/       an MP4 reader, an H.264 decoder and a video player
├── desktop/     parts of the desktop of OMG OS: the sound server
├── browser/     a web browser: HTTP, TLS, HTML, CSS, layout
├── draw/        the drawing library: fonts, shapes, pictures, and the fonts that come with OMG
├── ui/          the toolkit: buttons, text fields, lists, menus, dialogs, and a gallery of them
├── apps/        desktop applications: a text editor, a terminal, a file manager, the settings
├── desktop/     the OMG desktop: its window server, and the shell with bar, launcher and messages
├── apps/        desktop applications: a text editor, a terminal, a system monitor, a log viewer
├── apps/        desktop applications: a text editor, a terminal, a system monitor, a log viewer, a picture viewer
├── apps/        desktop applications: a text editor, a terminal, a system monitor, a log viewer, a picture viewer, a calculator
├── shell/       a command shell: pipes, jobs, history, completion
├── browser/     a web browser: HTTP, TLS, HTML, CSS, layout, fonts, pictures
├── gb/          OMG Boy: Game Boy (DMG), Game Boy Color (GBC), and Game Boy Advance (GBA) emulator
├── os/          OMG-OS 2.0: bare-metal 64-bit x86-64 bootable operating system
├── rg35xxsp/    OMG-OS Handheld Edition: native ARM64 SDL2 OS + OMG Boy + boot splash for Anbernic RG35XXSP
├── doom/        OMG-DOOM (Neon Citadel): 3D textured raycaster FPS engine with OOP entities & synth-metal audio
├── pulse/       Pulse: full-stack web framework (router, Jinja SSR templates, ORM, JWT auth, OpenAPI /docs, TestClient)
├── init/        the first program of OMG OS, which starts the others, and the `service` command
├── lib/         modules the tools import: lib.omg (helpers), http.omg (the HTTP server library), inflate.omg (gzip and zlib), utf8.omg
├── lib/         modules the tools import: lib.omg (helpers), http.omg (the HTTP server library), inflate.omg and deflate.omg (gzip and zlib), utf8.omg
├── lib/         modules the tools import: lib.omg (helpers), http.omg (the HTTP server library), inflate.omg and deflate.omg (gzip and zlib), big.omg (whole numbers of any size), utf8.omg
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
| `unix/wc.omg`    | `wc -l -w -m`           | Lines, words, characters per file plus a total. |
| `unix/grep.omg`  | `grep -F -n`            | Print lines (with line numbers, prefixed with path when more than one input) containing a literal substring. |
| `unix/hex.omg`   | `xxd`                   | 16-bytes-per-row hex + ASCII-gutter dump of any binary file. |
| `unix/sort.omg`  | `sort`                  | Concatenate inputs and print all lines sorted lexicographically (insertion sort, in place). |
| `unix/uniq.omg`  | `uniq`                  | Drop adjacent duplicate lines. Pair with `sort` for full dedup. |
| `unix/head.omg`  | `head -n N`             | First `N` lines (default 10) of each input; multi-file output uses `==> path <==` banners. |
| `unix/tail.omg`  | `tail -n N`             | Last `N` lines (default 10) of each input; same multi-file banners. |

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
| `dev/omg-fmt.omg`    | Minimal formatter: re-indents every line using 4-space units sized by accumulated `{ } ( ) [ ]` depth, strips trailing whitespace, preserves blank lines and the contents of strings, `f"..."` interpolated strings, and block comments. Idempotent. |
| `dev/omg-bundle.omg` | Inlines `import` statements into a single self-contained `.omg` file. Top-level names from each imported module are mangled to `__alias__name` (including inside `f"..."` interpolations) and exposed via a `freeze({ ... })` namespace dict; calls like `math.is_prime(97)` continue to work because the dict holds first-class closures. |
| `dev/omg-deps.omg`   | Prints the import graph of an OMG program as an indented tree. Detects cycles, marks unreadable files. |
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
| `browser/browser.omg` | A web browser: `omg --build tools/browser/browser.omg browser`, then `./browser https://example.com`. Fetches pages over HTTP and HTTPS, lays out their HTML and CSS, draws them with the system's fonts, shows PNG, JPEG and GIF pictures, follows links, goes back and forward, and sends forms; `--screenshot out.png` saves a picture of the page without opening a window. It runs the scripts of pages in a JavaScript engine of its own (`--no-js` turns that off); `tools/browser/js/run.omg` is that engine alone, a program that runs script files. Its parts can be imported alone: `tls.omg` (a TLS 1.3 and 1.2 client), `x509.omg` (certificate checks), `sha.omg`, `aead.omg` and `pk.omg` (hashes, ciphers, curves and RSA), `html.omg`, `css.omg`, `layout.omg` and `js/engine.omg` (JavaScript). See [`docs/11-browser.md`](../docs/11-browser.md). |
| `draw/canvas.omg` | The drawing library, for any program with a window: text in TrueType fonts with kerning, shapes with smooth edges, shadows, pointers, PNG, JPEG and GIF pictures. Comes with free fonts, so that a window has the same pixels on every machine. See [`draw/README.md`](draw/README.md). |
| `desktop/sound/soundd.omg` | A sound server for OMG OS that also runs on Linux: plays several programs at once, each with a volume, by answering the PulseAudio commands that the `audio_` builtins send. `desktop/sound/volume.omg` lists what is playing and sets volumes. See [`desktop/sound/README.md`](desktop/sound/README.md). |
| `ui/ui.omg` | The toolkit for programs with a window: buttons, text fields with undo and the clipboard, lists and tables, menus, dialogs, a light and a dark theme, any scale, everything from the keyboard. `ui/gallery/gallery.omg` shows all of it: `omg --build tools/ui/gallery/gallery.omg gallery`. See [`ui/README.md`](ui/README.md). |
| `desktop/server/server.omg` | The window server of the OMG desktop: `omg --build tools/desktop/server/server.omg omg-desktop`, then `./omg-desktop --window --run ./browser`. Shows the windows of OMG programs side by side, moves and resizes them, and gives them mouse, keyboard and clipboard; `--script` drives it from a file, with no screen, and `--screen` uses the one of the machine. Linux and OMG OS. See [`desktop/README.md`](desktop/README.md). |
| `desktop/shell/shell.omg` | The shell of that desktop: a bar with the open windows and a clock, a launcher that finds the installed programs, a background, messages from programs, light and dark. `./omg-desktop --window --session ./omg-shell`. `desktop/notify-send.omg` sends a message from a script. |
| `init/init.omg` | The first program of OMG OS: starts the services described in `/usr/lib/services` and `/etc/services` in order, starts them again when they crash, keeps their output in `/var/log`. `init/service.omg` is the command that shows and changes them. Can be tried on Linux with `--root DIR`. See [`init/README.md`](init/README.md). |
| `gb/omggb.omg`   | **OMG Boy** — a complete Game Boy (DMG), Game Boy Color (GBC), and Game Boy Advance (GBA) emulator with a built-in desktop GUI (`gb/ui.omg`: top menus, interactive `File > Open ROM...` / `Load GBA BIOS...` file browser, 5 clickable save-state slots, DMG palette swatches, ROM Info & Controls modals, live FPS status bar, `--no-ui` borderless mode), Sharp SM83 + ARM7TDMI (ARM + THUMB) CPUs, DMG/GBC & GBA Modes 0–5 PPU (affine rotation/scaling, OAM sprites, windows, blending), 44.1 kHz stereo PSG + GBA Direct Sound DMA audio, HLE GBA BIOS (`--bios` for real BIOS), MBC0/1/2/3+RTC/5 & GBA SRAM/Flash64/Flash128/EEPROM/RTC saves, TCP Game Link Cable for GB/GBC (`--link-host` / `--link-connect`), SM83 & ARM/THUMB assemblers (`gb/asm.omg`, `gb/gba_asm.omg`), standalone PNG screenshots (`gb/png.omg`), and bundled playable games **"STAR BOY"** (`--demo`) and **"HYPER STAR ADVANCE"** (`--demo-gba`). See [`gb/README.md`](gb/README.md). |
| `os/build_os.omg` | **OMG-OS 2.0** — a real bare-metal bootable 64-bit x86-64 operating system compiled from 8 modular kernel files directly to bootable `.img` (QEMU / real hardware) and Microsoft Fixed `.vhd` (VirtualBox / Hyper-V) disk images by OMG with zero C compiler, zero NASM, and zero linker. Includes a 16→32→64-bit VBE linear-framebuffer bootloader, 4-level 4 GiB paging, 8259A PIC + 48-vector 64-bit IDT + 100 Hz PIT, E820 PMM + coalescing heap, real preemptive multitasking, CPUID + PIT/RDTSC MHz calibration, PCI bus scanner, Sound Blaster 16 ISA DMA 4-voice polyphonic audio (+ PC speaker fallback), PS/2 keyboard & IntelliMouse scroll-wheel mouse, CMOS RTC, ATA PIO hard disk + persistent OMGFS v1 filesystem (10 starter files), an in-kernel **OMG-VM 2.0** interpreter (36 builtins incl. dynamic arrays & live `gfx_*` canvas), and a hardware-accelerated dirty-rect 64-bit `1024×768×32bpp` graphical desktop with 4 wallpaper themes and 10 built-in apps (`Terminal`, `OMG Edit`, `Files`, `SysMon`, `Paint`, `Snake`, `OMG Synth`, `OMG Calc`, `OMG 3D`, `OMG App Canvas`). See [`os/README.md`](os/README.md). |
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
- `is_ident_start(c)`, `is_ident_char(c)` — used by `omg-fmt`/`omg-bundle`/`omg-deps`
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
  `md2html.omg`, `tmpl.omg`, `omg-fmt.omg`, `omg-bundle.omg`, `ssg.omg`)
  accumulate output pieces in a list and join them in linear time with
  `list_join()`. `base64.omg` decode mode streams directly to disk.
- `sort.omg` uses in-place insertion sort: `O(N²)` comparisons and swaps.
  Quick for hundreds or a few thousand lines; slow for tens of thousands.

<!-- {% endraw %} -->
