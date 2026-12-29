# The large programs in `tools/`

`tools/` holds real programs written in OMG, about 70,000 lines in
all. They are the best examples of OMG at scale and the main reason
new builtins were added. None of them is part of the lockstep: change
them like any program, and test them with their suite. Each has a
human doc; this page says where things are and how to check your
work.

General rules for all of them:

- `bin/omg tools/...` runs machine code, and a build saves the time the
  compiler needs (1.3 s for the browser, less for the others). On the VM
  (`--vm`) they run, but hundreds of times slower.
- A built program that is still running blocks a rebuild of the same
  file ("Text file busy"): `pkill -x <name>` first.
- Unconditional, unreassigned, unshadowed top-level import calls
  (`mod.fn(...)` with matching arity) compile directly to `CALL`/`TCALL`
  with no dict-lookup overhead; only dynamic, reassigned, or shadowed
  aliases still pay dict lookup + `CALL_VALUE`. (`h264.omg` and
  `native-x64.omg` remain single large files for locality and to avoid
  cross-module state-snapshot friction.)
- See [pitfalls.md](pitfalls.md) before writing a lot of OMG.

## Small tools

| Path | What |
| ---- | ---- |
| `tools/unix/` | the commands of OMG OS, from `ls` to `awk`: see its [README](../../tools/unix/README.md). Suite: `tests/run.sh unix` |
| `tools/backup/` | `omg-backup`, older versions of files on a stick: see its [README](../../tools/backup/README.md). What is on a stick must stay readable for ever, by `recover.py` too. Suites: `tests/run.sh backup os-backup` |
| `tools/json.omg`, `base64.omg`, `tmpl.omg`, `md2html.omg` | format tools |
| `tools/nano.omg` | a terminal editor (raw-mode keyboard, a sidebar) |
| `tools/dev/omg-fmt.omg`, `omg-bundle.omg`, `omg-deps.omg` | formatter, import inliner, import tree |
| `tools/lsp/` | `omg-lsp`, the language server: what an editor wants to know about programs in OMG. Its lexer and tree (`lexer.omg`, `tree.omg`) keep exact places and survive broken code; new syntax goes there too, and what is said about a new builtin into `words.omg`. The VS Code extension carries it, compiled to JavaScript (`embedded.omg`). Formatting for everybody is in `format.omg`. See its [README](../../tools/lsp/README.md). Suite: `tests/run.sh lsp` |
| `tools/debugger/` | `omg-debug`, the debugger, as a command and for editors (DAP), with `omg-trace` in raw mode, which holds the program. It knows the layout of values and some names of the runtime: a change there needs one here. See its [README](../../tools/debugger/README.md). Suite: `tests/run.sh debugger` |
| `tools/dev/http-bench.omg` | HTTP load generator |
| `tools/lib/lib.omg` | shared helpers: `split_lines`, `trim`, `starts_with`, `contains`, `sort_strings`, `parse_int`, `path_split`, ... |
| `tools/lib/big.omg` | whole numbers of any size: `add`, `mul`, `split`, `power`, `text`, `parse`, ... |
| `tools/lib/inflate.omg`, `deflate.omg` | unpack and pack gzip and zlib, as a whole or a piece at a time |
| `tools/lib/brotli.omg` | unpacks Brotli, for web pages ("br") and WOFF2 fonts. Its dictionary, `brotli_words.omg`, is made by `make_brotli_words.omg` and adds 120 KB to a program |
| `tools/lib/archives.omg` | whole archives for programs with a window. Under it `packed.omg` (unpacks gzip, bzip2, xz and Zstandard: `gz.omg`, `bz2.omg`, `xz.omg`, `zstd.omg`), `tar.omg`, `zip.omg`, and `place.omg`, which keeps what comes out inside one directory |
| `tools/lib/lzo.omg` | unpacks LZO1X, which btrfs has |
| `tools/lib/aes.omg`, `xts.omg`, `cbc.omg`, `argon2.omg`, `pbkdf2.omg`, `sha256.omg` | what encrypted disks need. For files and passwords of our own use `std/crypto` and `tools/lib/crypt.omg` |
| `tools/lib/charset.omg` | about 60 character sets to Unicode and back, a piece at a time. `charset_tables.omg` is made by `make_charsets.omg` |
| `tools/lib/charset_guess.omg` | which old character set a text without a mark is in, for the editor and the names in zip files. `charset_letters.omg` is made by `make_letters.omg` |
| `tools/lib/xml.omg` | reads XML of any size, one step at a time, with namespaces, and writes it. No DTDs. Other programs have small readers of their own for what printers, scanners and drawings say |
| `tools/lib/parts.omg` | documents of Word, Excel and LibreOffice as packages: their parts, what leads where, macros, passwords, title and author; and writing them |
| `tools/lib/saving.omg` | writes a document that somebody works on: the old one is whole until the new one is on the disk, links stay links |
| `tools/lib/kinds.omg` | what a file is by its bytes: words for people, and a mime type |
| `tools/lib/own.omg` | how a program starts itself once more, for a second process that does the long or risky part |
| `tools/lib/keep.omg` | names and values on the disk that survive a crash and that several running programs share; only the owner can read them |
| `tools/lib/shared.omg` | where the files are that come with programs, such as fonts: what belongs to the system comes before folders that can be anybody's |
| `tools/test-all.omg` | runs the small tools once, cross-platform on Linux and Windows (cleans up its scratch dir) |

Suite: `tests/run.sh tools`. More in `tools/README.md`.

## HTTP server: `tools/lib/http.omg`

An HTTP/1.1 server library: one process, one loop around `tcp_poll`,
non-blocking sockets, routes with `:params`, static files with ranges
and caching headers, keep-alive, limits and timeouts, answers that
come later or in pieces, a clean stop on Ctrl-C (`interrupted()`).
About 45,000 requests a second, about 800 on the VM.

```omg
import "tools/lib/http.omg" as http     # path relative to this file
alloc app := http.server({port: 8080})
app.get("/hello/:name", proc(req) {
    return http.text(200, f"hello, {req.params.name}\n")
})
app.listen()
```

- `tools/site/http_server.omg [webroot] [port] [--host A] [--list]
  [--cache S] [--quiet]` serves a folder; `tools/site/demo_app.omg` is
  an example app; `tools/site/ssg.omg` is a static site generator.
- Handlers run inside the loop: one that computes for a second stalls
  every connection. Long waits use `http.pending()` and answer later.
- Not there: TLS on the server side, HTTP/2, WebSockets, compression.
- Docs: [`docs/09-http-server.md`](../09-http-server.md). Suite:
  `tests/run.sh http` (test app `tests/http/app.omg`, scripted client
  `tests/http/client.omg`).

## SQL database: `tools/db/`

`omgdb.omg` (REPL and `-e` / stdin modes), `sql.omg` (parser),
`exec.omg`, `wire.omg` (4 KB pages, big-endian). `CREATE`, `INSERT`,
`SELECT`, `DELETE`, `DROP` with `WHERE` and `ORDER BY`; no indexes,
joins or transactions. Docs: `tools/db/README.md`. Suite:
`tests/run.sh db` (files written by the interpreted database must be
read by the built one and back).

## Video and sound: `tools/video/`

- `film.omg` opens any film and hands out packets; behind it `mp4.omg` (MP4 and
  MOV, also in pieces), `mkv.omg` (Matroska, WebM) and `ts.omg` with `streams.omg` (recordings of television and camcorders). `words.omg` reads
  subtitles, `tools/audio/packets.omg` the sound of a track, `colour.omg` makes
  pixels of a picture, `hdr.omg` what a usual screen can show of HDR. `h264.omg` (H.264 Baseline, Main and High decoder, 8-bit
  4:2:0, also interlaced, bit-exact with ffmpeg), `mpeg2.omg` (MPEG-2 and MPEG-1; every proc in it begins with `m2_`), `vp8.omg` (VP8, bit-exact with libvpx;
  the half of it that WebP pictures need too is `tools/draw/vp8.omg`), `vp9.omg` (VP9 with
  8, 10 and 12 bits, bit-exact with libvpx, in seven files `vp9*.omg`), `av1film.omg` (AV1, bit-exact with
  dav1d for all films that were tried, in twelve files `av1*.omg`), `decoder.omg` (all
  of them used in one way), `team.omg` (the same on several
  processors: copies of the program that share the pictures; whatever changes the
  books of `h264.omg` has to do so in all of them alike, also for pictures that they do
  not decode), `av1team.omg` and `vp9team.omg` with `readers.omg` (AV1 and VP9 on several processors: one copy reads the bits and the others
  build the pictures, in bands), `aac.omg` (AAC-LC), `play.omg` (a simple player in one file),
  `mp4info.omg` and `aacinfo.omg` (checksums per picture or per block of sound).
- H.265 is apart from these: `h265.omg` (Main and Main 10, five files `h265*.omg`),
  `heic.omg` with `tools/draw/heif.omg` (HEIC photos). Nothing that OMG or OMG OS comes
  with may import them ([why](../10-video.md#patents)): the film player and the picture
  viewer start `omg-films-hevc` and `omg-pictures-heic` if somebody built these. Suite
  of its own: `h265`.
- HE-AAC is apart in the same way: `heaac.omg` with `sbr.omg`, `sbrtables.omg` and `ps.omg`. The players start
  `omg-sound-heaac` (`tools/audio/heaac.omg`) if somebody built it. Suite of its own: `heaac`.
- Uses byte lists heavily; `bytes_copy` for motion compensation. The loops over
  samples take eight at a time, and they are fast only if the compiler joins the
  eight loads and stores: it does if it is certain that the list is a byte list and
  the place an Int, all of it on one line, no offset negative. What comes out of a
  dict is never certain, nor what `for i, x in lists` gives, so planes and tables are lists of the module that begin as
  `bytes_repeat(0, 0)`, or parameters.
- Checking a change: decoding is exact, so `mp4info.omg --frames`
  must match ffmpeg's frame CRCs. Fixtures and their checksums are in
  `tests/video/`, whose README says how to make random clips and how to see
  whether they would notice a mistake; `tests/run.sh video` runs them, plus the window and
  sound when Xvfb and PulseAudio exist.
- A window without a screen: `Xvfb :99 -screen 0 1024x768x24 &`, then
  `DISPLAY=:99 ./play clip.mp4`. Sound without speakers: a PulseAudio
  or PipeWire server with no real device behind it
  ([`docs/10-video.md`](../10-video.md), end of the sound section).
- Docs: [`docs/10-video.md`](../10-video.md).

## Music files: `tools/audio/`

- `mp2.omg` is the sound of television, for films only. `audio.omg` opens any kind of music file: MP3, FLAC, Ogg Vorbis, Opus, AAC and Apple
  Lossless in MP4 files, WAV, AIFF. `tags.omg` reads titles and covers.
- Only `+ - * /` in the arithmetic, so every back end gives the same numbers
  and `tests/audio/*/list.txt` keeps sums of them.
- Checking a change: `tests/run.sh audio`. Then thousands of random files by
  `tests/audio/*/make.py` against another program, as
  `tests/audio/README.md` says: files of encoders use a small part of what a
  format allows.
- Docs: `tools/audio/README.md`.

## Sound server: `tools/desktop/sound/`

- `soundd.omg` (connections and commands), `wire.omg` (PulseAudio's
  packets), `mixer.omg` (streams, rates, volumes), `out.omg` (where the
  sound goes), `cards.omg` (which card is played on, and what is kept of
  each), `client.omg` and `volume.omg` (see and set volumes, choose a card).
- It answers what `os_snd_*` in `src/runtime/x64/linux.omg` sends. A new
  command there needs an answer here.
- No socket is ever waited for, and nothing in the loop may take longer
  than the output's lead (40 ms).
- Checking a change: `tests/run.sh sound`. To look at sound, play into a
  file: `./soundd --socket /tmp/s --out x.wav &`, then
  `PULSE_SERVER=unix:/tmp/s ./program`.
- Docs: its [`README.md`](../../tools/desktop/sound/README.md).

## Command shell: `tools/shell/`

- `syntax.omg` turns text into a tree, `expand.omg` words into arguments,
  `run.omg` runs the tree; `line.omg` edits a line. The table of all
  files is in its [`README.md`](../../tools/shell/README.md).
- No `fork()`: a part of a script that must run beside the rest runs in
  a second process of the same program, which gets its text and a copy
  of the state (`state.omg`). What you add to the state must be packed
  there too, or it is missing on the other side of a `|`.
- Checking a change: `tests/run.sh shell`. dash is the reference, bash
  says where POSIX leaves the answer open. For more random scripts than
  the suite has time for, see
  [`tests/shell/README.md`](../../tests/shell/README.md).

## SSH: `tools/ssh/`

- `lib/link.omg` is the protocol without sockets, for both sides, so tests can
  sit in between; `lib/channels.omg` the streams in one connection;
  `lib/session.omg` joins them to sockets, pipes and terminals in one
  `tcp_poll`. Nothing in there may wait for one thing only.
- `sshd.omg` listens and forks; `lib/server.omg` is one connection and runs as
  root. Whatever it starts for somebody goes through its `start()`, which
  gives up root's rights.
- Names and texts of the other side are bytes that may hold anything:
  `wire.harmless()` before they go to a terminal or a log.
- The reference is OpenSSH, also for options, exit codes and files. What is
  not done is refused with a message and not passed over in silence.
- Checking a change: `tests/run.sh ssh os-ssh`. With `openssh-server`
  installed the first one also runs both ways against it.

## Web browser: `tools/browser/`

About 119,000 lines: HTTP/1.1 and HTTPS with TLS 1.3 and 1.2 written in
OMG, HTML and CSS parsing, layout, TrueType fonts read from the
system, PNG/JPEG/GIF/WebP, painting, forms, history, and a JavaScript engine
with a DOM.

```sh
bin/omg --build tools/browser/browser.omg browser
./browser https://example.com
./browser https://example.com --screenshot page.png --size 1280x900   # no window needed
bin/omg --build tools/browser/js/run.omg jsrun
./jsrun script.js                 # the JavaScript engine alone
```

| Part | Files |
| ---- | ----- |
| the browser: window, address bar, network, files, which page is on show, its own pages (history, bookmarks, files) | `browser.omg` |
| pages inside of pages (ADR 53) | in the browser: `family.omg` (who is in whom, one picture of all), `hands.omg` (whose the mouse and keys are), `wires.omg` (message ports), "frame" in `browser.omg`; in the page: `framed.omg` (`<iframe>`), `others.omg` (`parent`, `contentWindow`), `posts.omg` (values as bytes) |
| scripts that reach into frames of their own site (ADR 63) | in the page: `near.omg` (objects of another page), `moved.omg` (nodes that go there); in the browser: `turns.omg` (whose turn it is) |
| the page: loading what belongs to it, forms, the mouse and keys, what scripts ask of the window | `page.omg` |
| between the two | `pages.omg` (starting and ending the processes), `link.omg` and `door.omg` (how messages go over), `pane.omg` (the page's end), **`guard.omg` (what a page may say, and what it gets)**, `confine.omg`, `own.omg` |
| other windows, which are other programs; files that are saved; what is kept on the disk | `windows.omg`, `saving.omg`, `profile.omg` |
| network | `url.omg` (the one reader of addresses), `hosts.omg`, `mimes.omg`, `net.omg`, `io.omg` (HTTP, proxy) |
| fonts of pages | `descriptors.omg` (what `@font-face` can say), `webfonts.omg` (which font has a letter: `pick()`; what has to be fetched), `fontset.omg` (`FontFace`, `document.fonts`); `page.omg` asks for the files (`load_fonts()`) |
| characters | `letters.omg` (normal forms, marks, directions), `classes.omg` (kinds of characters, capital and small letters), `breaks.omg` (where a line may end), `tongues.omg` (rules of single languages, names of languages); the tables are generated by `mkletters.omg` |
| who may do what | `site.omg` (same origin, CORS, referrer), `csp.omg` (a page's own rules), `cookies.omg`, `logins.omg` (Basic and Digest; the dialog for them is `asking.omg`), `names.omg`, `suffixes.omg` (generated by `mksuffixes.omg`) |
| TLS and crypto | `tls.omg`, `sha.omg`, `aead.omg`, `pk.omg` (curves, RSA, big numbers), `x509.omg`, `revoked.omg` (CRLs, stapled OCSP), `roots.omg` (generated by `mkroots.omg`) |
| documents | `html.omg`, `tree.omg` (the parser), `entities.omg`, `css.omg`, `tokens.omg`, `grammar.omg`, `shorts.omg`, `selectors.omg`, `rules.omg` (what is right and how it is written), `sums.omg` (`calc()`), `moves.omg` (`transform`), `computed.omg` (`getComputedStyle`), `queries.omg` (media queries) |
| elements for scripts | `faces.omg` (interfaces and their properties), `lists.omg` (lists that are alive), `rows.omg` (tables), `children.omg` and `attrs.omg` (changing the tree and its attributes), `inner.omg` (`innerText`), `images.omg` (what scripts hear of an `<img>`), `sketch.omg` and `matrix.omg` (`<canvas>`, `DOMMatrix`), `watch.omg` (MutationObserver), `walk.omg` (TreeWalker, NodeIterator), `customs.omg` and `internals.omg` (customElements), `flat.omg` and `shadows.omg` (shadow trees), `happen.omg` (events and their ways), `styles.omg`, `sheets.omg`, `blocks.omg` (style sheets), `frames.omg` (requestAnimationFrame, ResizeObserver, IntersectionObserver), `checks.omg` (what is wrong with a field), `blobs.omg` (Blob, File, FileReader) |
| selecting and writing | `chosen.omg` (what is selected, as one sees it), `ranges.omg` (the same for scripts), `reach.omg` (Tab and the caret), `typed.omg` (keys in fields), `writing.omg` (`contenteditable`: keys and `execCommand()` change the document), `compose.omg` (input methods) |
| forms | `forms.omg` (what they send), `picker.omg` (the dialog for files; `panel.omg` has the window that the browser's dialogs are in); sending starts at `send()` in `page.omg` |
| the mouse, `:hover` and the like | `mouse.omg` (events for scripts), `states.omg` (what sheets ask about); `in_state()` in `page.omg` works out styles again |
| layout | `layout.omg` (blocks, lines, floats, positions), `flex.omg`, `grid.omg` with `tracks.omg`, `tables.omg`, `align.omg` (sharing out room), `controls.omg` (how controls look), `menus.omg` (which options are chosen), `counters.omg` (numbers of lists, `content`, quotation marks), `rolls.omg` (boxes that scroll, what sticks) |
| drawing | `paint.omg`, `backdrop.omg` (backgrounds, masks, shadows), `clips.omg` (`clip-path`), `pictures.omg` (pictures and drawings in their places), `sources.omg` (which file of several), and the shared library [`tools/draw/`](#drawing-library-toolsdraw) |
| scripts | `dom.omg` (document, events, timers, fetch, storage), `loader.omg` (modules and import maps: fetching them), `js/` (`parse`, `compile`, `core` with the heap and collector, `pattern` and `matcher` for regular expressions, `collate` for sorting names, `lib_*`, among them `lib_module` for linking and running modules, `engine` to import, `run` for the command line) |

Things to know before changing it:

- **A page runs in a process without rights** ([ADR 49](../adr/0049-pages-without-rights.md)),
  started by the browser with `--page`. In everything that `page.omg` imports, opening a
  file, starting a program or connecting raises a ValueError: ask the browser with
  `pane.ask()` or `pane.fetch()`, or open it before `confine.now()`. A new message or question needs
  a line in `guard.omg`, an answer that does no harm to the user when somebody evil asks, and
  a lie in `tests/browser/pages/js/lies/`.
- **A window can have several pages, each with a process** ([ADR 53](../adr/0053-a-page-in-a-frame-is-a-page-of-its-own.md)).
  In `browser.omg` `page` is the one of the window; what a message is about is `p`, whose `p.no` names it in `family.omg`. What only the page of
  the window may do needs a look at which it is. What asks for the click of a user asks for one in that page.
- Every other page is a stranger, one of the same site too. `posts.omg` reads bytes that a
  process sent which may no longer be ours: kinds, sizes, dates, and numbers that refer to others are checked there.
- **Every change that writing makes goes through the five procs under "changes" in `writing.omg`**, or it cannot be
  taken back. After each event the document may be another one: ask `is_there()` and `can_write()` again. Compare with Chromium by
  steps made up at random; `tests/browser/pages/js/writing.html` keeps the cases.
- **The browser's process never parses what a page brought along**: no HTML, no CSS, no
  pictures, no fonts. It passes bytes on.
- The JavaScript heap is a list of records indexed by Int handles, with
  a mark-and-sweep collector that runs between tasks. **Any new place
  that keeps handles (a module global, a pending task) must be
  reachable from a root registered with `add_roots`, or the collector
  frees it under the script.** Run every test again with
  `--collect-always` after touching anything that holds handles.
- **Whatever fetches something for a page says so**, with
  `net.ask(kind, page_url)`. `net.ask(kind, "")` means that the user
  asks, who may read files and gets all cookies.
- **Elements of drawings have `ns`** (`"svg"` or `"math"`), and names in
  small letters like all others; `html.proper()` gives the usual ones.
  What style sheets say of them is in `node.style["-own"]`, also for
  those that are not shown (`css.look_at`).
- **A page can say any number**: `width: 1e30px`, a turn of `1e30deg`,
  a shadow of 20,000 pixels. A length is never more than `sums.MOST`
  and a number never more than `util.MOST`, but what is worked out from
  two of them can be, so hold it again (`sums.held`), multiply with
  `1.0 *` before comparing areas, and make pictures and maps only of
  what is seen (`round.seen`, `pictures.bounded`). `floor()` of more
  than 64 bits, `list_repeat()` of too much and a loop over tiles that
  nobody sees have all ended the browser. `tests/browser/absurd.txt`
  has examples. An error in layout or painting shows a page that says
  so (`trip()` in `page.omg`); running out of memory cannot be caught.
- **There are two trees**: `node.kids` is what scripts and the parser
  see, `flat.kids_of(node)` what is shown (shadow trees and slots). Styles,
  boxes, the mouse and everything else that looks at a page as a reader
  does use the second, and `dom.shown_in(node)` to go up.
- **`==` compares dicts and lists by what is in them.** To ask whether two
  nodes or boxes are the same one, compare `nid`, `uid` or `tid`.
- **`cmds` in `paint.omg` nests**: 4 and 5 (cut off), 14 and 15 (one
  see-through picture) come in pairs.
- **`flex.omg`, `grid.omg` and `tables.omg` get the procs of
  `layout.omg` handed over** with `begin()`, because modules cannot
  import each other in a circle. A box is laid out more than once (a
  flex box asks how large its items would be first), so what `lay()`
  leaves in a box must not depend on what it found there. Widths that
  were worked out are kept in the box; `forget_widths()` when the reason
  for them changes.
- After any change to the layout, compare with Chromium on pages made up
  at random: `node tests/browser/layouts.js BROWSER SEED COUNT KINDS`.
  It cuts what differs down to a few boxes. What it finds and is mended
  goes into `tests/browser/pages/js/layout.html`. Whole pages, with and
  without a doctype: `node tests/browser/whole.js --random SEED COUNT >
  FILE` writes them with Chromium's answers, `check whole FILE` compares.
- **Old pages** (`doc.quirks`, `doc.nearly`): `css.by_old_rules()` has to
  be told before a style sheet is read, and `layout.build()` looks at the
  document. `old_rules` and `low_lines` in `layout.omg` are for all boxes
  of the page.
- JavaScript numbers are Floats always; `undefined` is OMG's none;
  `null` is handle 0.
- Options: `--screenshot FILE`, `--size WxH`, `--scroll N`,
  `--page-only`, `--proxy HOST:PORT`, `--ca-file PEM`, `--no-js`,
  `--console`, `--dump`, `--wait MS`, `--verbose`,
  `--collect-always`.
- Tests: `tests/run.sh browser` runs offline. `tests/browser/js/*.js`
  must print what Node prints (`want/`); pages under
  `tests/browser/pages/` must log what Chromium logs; crypto against
  reference vectors and Project Wycheproof's; TLS against `openssl
  s_server` when present.
  `tests/browser/check.omg` exposes each part on the command line;
  `tests/browser/README.md` says where every fixture came from.
- Docs, including the full list of what is and is not supported:
  [`docs/11-browser.md`](../11-browser.md).

## Packages: `tools/pkg/`

`omg-pkg`: packages for projects, and programs to install; `omg-index`: a
public list of packages. The guides are
[`docs/13-packages.md`](../13-packages.md) and
[`docs/14-keeping-a-list.md`](../14-keeping-a-list.md), the reasons are in the
decision records [11](../adr/0011-packages.md) and
[81](../adr/0081-packages-for-everybody.md).

| File | What it does |
| ---- | ------------ |
| `pkg.omg` | the command line; nothing else prints |
| `home.omg` | which `omg` and which sources a person has; what the command line and the window share |
| `names.omg`, `version.omg`, `manifest.omg` | what may be called how, versions, reading and changing `omg.toml` |
| `archive.omg` | packing, and reading archives that nobody vouches for |
| `signify.omg`, `../lib/ed25519.omg` | keys and signed files as OpenBSD's `signify` has them |
| `source.omg`, `publish.omg` | using a source, and running one |
| `git.omg`, `repos.omg` | reading a Git repository over https, and packages that are one |
| `reach.omg` | what the code of a package can do outside of the program |
| `author.omg`, `submit.omg` | what authors sign; `publish` and `withdraw` for a public list |
| `alike.omg` | names that can be taken for others |
| `index.omg`, `keep.omg`, `pages.omg`, `list/` | `omg-index`: checking what people send, signing, the pages to look through, the files of a new list |
| `resolve.omg`, `project.omg` | which versions; `omg.lock` and `packages/` |
| `programs.omg` | installing, upgrading, taking away |

- What comes from outside goes through `names.path_fault` before it is a
  path, and through `names.printable` before it is on a terminal.
- Nothing that somebody made is overwritten. What `omg-pkg` put there it
  knows by its hash (`packages/NAME/.omg-package`,
  `share/omg-pkg/NAME.toml`).
- What is fetched from a stranger has a limit before it is unpacked: bytes,
  files, depth. A new way in needs one, too.
- An archive is the same bytes for the same files, forever: published
  hashes depend on it. A change in `archive.pack` or in
  `tools/lib/deflate.omg` gives other hashes to what is packed from then
  on, so `publish` of an unchanged version would be refused.
- Suite: `tests/run.sh pkg`. `tests/pkg/web.sh` does the same with real
  repositories on the internet, and is not part of any run.

## Drawing library: `tools/draw/`

Fonts, shapes and pictures for every program with a window: `canvas.omg`
(what is drawn into), `font.omg`, `shape.omg` (curves to pixels),
`symbols.omg` (pointers, window buttons), `round.omg` (boxes with round
corners), `gradients.omg`, `shadows.omg`, `filters.omg` (blurring and
the other filters of CSS), `image.omg` (PNG and GIF; JPEG and WebP have
files of their own), `svg.omg` with `path.omg` and `layer.omg` (SVG),
`board.omg` and `sheet.omg` (what a `<canvas>` is drawn with),
`colors.omg` (colours as CSS writes them), and `fonts/` with Inter,
Liberation, Noto for other scripts and signs, and Twemoji. Start with
[its README](../../tools/draw/README.md).

- **The browser must go on painting the same pixels.** It uses
  `font.pick`, whose fonts are not "fine": whole widths, no kerning,
  arcs followed less closely. New things go to fine fonts (`font.own`).
- Text of `font.own` has the same pixels on every machine, so tests may
  compare checksums of pictures that hold text. Set
  `OMG_FONTS=tools/draw/fonts` in such a test.
- Suite: `tests/run.sh draw`. Kerning is compared with HarfBuzz and
  letters with FreeType, SVG with Chromium; `tests/draw/README.md` says how the answers
  were made.

## Toolkit: `tools/ui/`

Buttons, text, lists, tables, menus and dialogs on top of the drawing
library, for every program with a window. Start with
[its README](../../tools/ui/README.md); `tools/ui/gallery/` shows all
of it. Use it for new programs instead of drawing buttons by hand.

- Widgets form a tree. Layout asks each for `wide()` and `tall(w)`,
  then `put()` gives it a place. **A widget that shows something else
  must call `damage()`, or `changed()` if its size may differ too**: a
  window draws again only what was damaged.
- Compare widgets by `id`. `==` walks through all they hold, and they
  hold one another.
- `set_at()`, `set_on()` and `set_text()` do not call the program back;
  `choose()` does, as when the user chooses.
- Sizes in fields are for a scale of 1. What is drawn goes through
  `theme.px()`, colours come from `theme.color`, and never from a
  number in a widget. With high contrast (`theme.now.strong`) a shade is
  not enough: it needs a line around it.
- Whatever can be used with the mouse can be used with the keys, and has
  a `name`, a `role` and `states()` that say all that eyes would see. A
  screen reader reads them to people
  ([how](../../tools/ui/README.md#for-who-does-not-see-it)), so an empty
  name is a fault like a missing picture.
- Suite: `tests/run.sh ui`. It opens no window: it hands `Window.handle`
  the events and reads `Window.outline()`. A change that is meant to
  change how things look has to change `tests/ui/pictures.txt`
  ([how](../../tests/ui/README.md)).
- On an X server a window is `xwindow.omg`, which speaks to the server
  itself with `tools/desktop/x11.omg`; everywhere else it is one of the
  runtime (`screen.omg`). `OMG_WINDOW=runtime` asks for that one, so a
  change to either is tried with both.
- What is dragged from one program to another follows XDND 5
  (`xdnd.omg`). Whatever another program says is untrusted: its paths may
  not exist, its answers may never come, and it can end at any moment.
  Suite: `tests/run.sh drag`; `omg-desktop --script` has the steps
  `down`, `move`, `up` and `place` for more.

## The code editor: `tools/code/`

OMG Code is an editor for programs in any language that works as VS Code
does, with the same names for commands, settings and keys, and with its
extensions. [`README.md`](../../tools/code/README.md) is for who uses it,
[`DESIGN.md`](../../tools/code/DESIGN.md) for who changes it: services,
places, processes, and the rules that keep typing fast.

- Look up what VS Code does before you decide what something should do.
  Whoever comes from there notices every difference.
- The window never waits: for the disk, for a program, for a long text.
  Whatever may take more than some milliseconds goes into another process
  (`omg-code --part NAME`) or into slices.
- `tests/code.sh NAME` runs one of its test programs.

## Desktop applications: `tools/apps/`

Programs for everyday work, on the toolkit: the text editor in
[`edit/`](../../tools/apps/edit/README.md), the terminal in
[`term/`](../../tools/apps/term/README.md) and the file manager in
[`files/`](../../tools/apps/files/README.md). Their READMEs say what each
file is for.

- What a window shows is a class that takes the `Window` (`Editor` in
  `editor.omg`), and the file with `main()` only starts it. That way a
  test can use all of it without a screen.
- The text of a user must never be lost. Anything new that closes,
  replaces or reloads a text needs a test in `tests/edit/edit_test.omg`.
- The terminal's model, `term/screen.omg`, has to do what xterm does.
  Programs count on details nobody would guess, so look up a sequence
  before changing it, and compare with tmux (`tests/term/tmux.py`).
- What a program writes into a terminal must never come back as if the
  user had typed it: answers hold numbers, not text it has chosen.
- The settings (`settings/`) write one file,
  `~/.config/omg/desktop.toml`; `tools/desktop/settings.omg` reads and
  changes it for all programs. A new setting goes there first, with a
  check of its value.
- A file must never be lost either. All that changes files goes through
  `files/jobs.omg`; after a change there, run the tests with many more
  random jobs, also as somebody who is not root
  ([how](../../tests/files/README.md)).
- The spreadsheet (`sheets/`) is a window over [`tools/sheet/`](../../tools/sheet/README.md), which has the cells,
  formulas and files. Cells change only through a `Work` of `book.omg`, or undo and the working out miss it. What a
  reader of files skips has to be counted (`strange.add`), so that people are told before it is lost.
- `code/` is `edit/` with a project around it: a change of `edit/editor.omg` or `edit/syntax.omg` is
  one of both, so run the suite `code` as well.
- Suites: `tests/run.sh edit code term files settings sheet`.

## Desktop: `tools/desktop/`

The window server and the shell (bar, launcher, background, messages) of
the desktop, as ordinary programs
([ADR 4](../adr/0004-the-desktop-is-programs.md)). Linux and OMG OS.
Guide: [its README](../../tools/desktop/README.md), with a table of the
files.

```sh
bin/omg --build tools/desktop/server/server.omg omg-desktop
./omg-desktop --window --run ./browser      # in a window
./omg-desktop --screen --run ./browser      # on /dev/fb0 with /dev/input
./omg-desktop --script steps.txt            # no screen: clicks, types, saves pictures
bin/omg --build tools/desktop/shell/shell.omg omg-shell
./omg-desktop --window --session ./omg-shell
```

- Any program with a window can be tested this way, without Xvfb:
  `server/script.omg` lists the steps. Wait for what a program does with
  `wait`, `gone` and `until`, never with `sleep`.
- What the server can answer is what `src/runtime/x64/linux.omg` and
  `tools/desktop/x11.omg` ask. When one of them starts to use another
  request, add it to `server/requests.omg`, its least length to `LEAST`,
  and a check to `tests/desktop/protocol.omg`.
- Everything that arrives from a program is untrusted: check lengths and
  who owns a window before using them. The random requests in the suite
  find what was forgotten; `protocol SEED ROUNDS` runs more of them.
- What the keys write is tested without a server, for every keyboard:
  `tests/desktop/keys.omg`. `server/layouts.omg` and `marks.omg` are
  written by `server/make_layouts.omg`; change that and run it again.
- The shell is tested by what a screen reader would say about it:
  `omg-shell --outline FILE`, and `until file FILE TEXT` in a script. Its
  windows are the toolkit's; `shell/host.omg` puts them on the screen.
- A program for the launcher needs a `.desktop` file; those that come
  with OMG OS go to `tools/desktop/usr/share/applications`.
- What programs tell the screen reader (`_OMG_ACCESS`, `_OMG_WHOLE`) and
  the magnifier (`_OMG_FOCUS`) is secret: `server/reader.omg` decides who
  may read it. A new property of that kind is added to its list. The
  reader alone may type for the user (`_OMG_TYPE`).
- What the reader says is decided in one place, `reader/words.omg`, and
  every line of it is tested: `tests/run.sh reader`
  ([how](../../tests/reader/README.md)).
- Suites: `tests/run.sh desktop desktop-shell reader`.

## Reading scans: `tools/ocr/`

What makes text out of pictures of text ([its README](../../tools/ocr/README.md)).

- The networks in `models/` are those of Tesseract, byte for byte, without the lists of words. They are
  not ours to change; their licence lies beside them.
- `net.omg` counts like Tesseract, in whole numbers. When the network itself seems to be wrong, give the
  same strip to `tesseract --psm 13` before you look for a mistake there: nearly always it is
  the line (`layout.omg`) or its height (`_even_out`).
- A rule in `layout.omg` that helps one page harms another one. Real pages decide, many of them, and some that
  nobody has looked at while writing the rule. Their collections are not in the repository, because
  not everybody may pass them on; the README says where they come from.
- `found`, what reading a page gives, goes between processes as JSON. Only plain values belong
  into it.
- Suite: `tests/run.sh ocr`. Its pages are made by `tests/ocr/page.omg`.

## The voice: `tools/speech/`

What the screen reader speaks with
([its README](../../tools/speech/README.md)).

- `english_data.omg` is written by `make_english.omg`; a word that is
  said wrongly goes into `OURS` in `english.omg`.
- Text is read as people say it in `text.omg`; every rule there has a
  line in `tests/speech/texts.txt`.
- A change to `phones.omg`, `tune.omg` or `synth.omg` passes the suite as
  long as there is sound. Whether it can be understood is measured by
  hand, before and after: `tests/speech/hear.py`.
- Suite: `tests/run.sh speech`.

## Braille: `tools/braille/`

Texts in Braille and back, and displays on USB
([its README](../../tools/braille/README.md),
[ADR 35](../adr/0035-braille-displays.md)). The screen reader uses it:
`reader/fingers.omg` decides what a display shows, `reader/keys.omg` what
its keys mean.

- `codes/` has a file for each language. The rules are facts; the tables
  of liblouis are under the LGPL and may be compared with, not copied.
- `typing.omg` has no tables of its own: a reading of cells counts when
  `braille.omg` writes it with the same cells. A mistake in what comes
  back is mostly one of the order in which readings are tried.
- Devices are imitated by `tests/braille/things.omg`. A new kind of
  display goes in there as well, with everything that it does oddly.
- What a user does with a display is a script of the suite `reader`, with
  the steps of `tests/braille/user.omg`.
- Suites: `tests/run.sh braille reader`.

## Input methods: `tools/typing/`

Chinese, Japanese, Korean, Vietnamese, Amharic and Tamil99 from the keyboard
([its README](../../tools/typing/README.md),
[ADR 21](../adr/0021-input-methods-in-the-program.md)).

- A method knows nothing of windows; `tools/ui/typing.omg` shows what it
  has, and `tools/browser/compose.omg` stands in for a window in the
  browser. The window server only says which method is on.
- Emoji and signs by their names (Ctrl+.) are a method as well,
  `signs.omg`. The voice says what `names.omg` calls them.
- `data/*.words` are written by `make_pinyin.omg`, `make_kana.omg` and
  `make_signs.omg` from files that are not here; the top of each says where to get them. Every
  source has a line in `data/LICENSES.txt`. Nothing under a share-alike
  licence goes in.
- A change to how a text is chosen passes the suite as long as the lists
  hold. Whether it is better is measured by hand:
  `tests/typing/measure.omg`.
- Never let a test touch the words of whoever runs it: set
  `XDG_DATA_HOME`.
- Suites: `tests/run.sh typing ui`, and `desktop-shell`, `browser` and
  `reader` for the scripts and the page.

## Other languages: `tools/lang/`

The desktop speaks 19 languages ([its README](../../tools/lang/README.md),
[ADR 26](../adr/0026-the-desktop-in-other-languages.md)).

- A new text for people needs nothing where it goes straight into a label,
  a button, a menu or a title of the toolkit. Put together, it goes through
  `say.fill` or `say.many`, never an f-string.
- After any change of a text run `omg tools/lang/collect.omg`, and translate
  what is new in the 18 files `tools/lang/data/*.po`. The suite `lang` fails
  until you do. Texts that were changed are new ones; the old ones stay in
  the file, marked with `#~`.
- Text that is not looked up where it stands needs a comment `# say these`;
  `collect.omg --rest` lists what may have been forgotten.
- Compare with an English text only before it is looked up: a program that
  checks `label.text == "None"` is wrong in German.
- Tests set `OMG_LANGUAGE=en` (`tests/lib.sh` does), or they depend on who
  runs them.
- A widget counts x in the direction of reading, and says when it does not:
  [the toolkit](../../tools/ui/README.md#from-right-to-left).
- Suites: `tests/run.sh lang ui`, and `desktop-shell` for the shell.

## Tasks at set times: `tools/cron/`

- `crond.omg` is the service, `table.omg` reads a crontab and says when a line
  comes next, `moment.omg` reads the times of `at`. The commands are in
  `tools/unix/` and talk to it over a socket.
- `tests/run.sh cron` gives the service a clock that stands still until the
  script moves it. Whatever has to do with time is tested that way, not by
  waiting.
- It runs as root, so it opens no file of a user: `tools/lib/theirs.omg`.
- The window for it is `tools/apps/planned/`: it changes single lines of the same
  crontab and leaves the rest of the file as it is. `tests/run.sh planned` runs it
  against the real service with a clock that is moved.
- Docs: its [`README.md`](../../tools/cron/README.md), and that of
  [the window](../../tools/apps/planned/README.md).

## Mail: `tools/mail/`

The [README](../../tools/mail/README.md) lists the parts, and [ADR 62](../adr/0062-mails-are-read-from-the-disk.md) says why they are cut like that.
Passwords are in [`tools/keys/`](../../tools/keys/README.md) ([ADR 61](../adr/0061-passwords-that-programs-keep.md)).

- **Never near an account of a person.** `tests/mail/server.py` is a server for tests, Dovecot and Postfix can run on a
  machine without being installed. What is said about Google, Apple and others in `guess.omg` comes from their help pages:
  read these again before you change it.
- Only `post.omg` talks to servers. The window writes into the store (`box.ask`), tells the postman `{do: "act"}`, and shows what is on the disk.
  Something that a window should wait for is a mistake.
- A folder, its name and a subject are what a stranger wrote. In a window `as_is` keeps them from being translated; the command
  sends them through `clean()`, so that they do nothing to a terminal.
- A mail in HTML gets nothing from outside. A new question of the page process has to be refused in `sight.omg`, and its default is no.
- Only `omg-mail --vault` has secrets of keys ([ADR 67](../adr/0067-signed-and-encrypted-mails.md)). What was encrypted is never written to the disk as it is, and what
  belongs to a signed or encrypted mail is shown without anything that stood around it. Ask what the other half of the mail could be whenever you
  change `sealed.omg`: that is how other programs were fooled. Then `tests/mail/vault.py PROGRAM FOLDER 2500` with a few values of `SEED`.
- Errors that a user sees are texts of `say.fill`, raised with one of the kinds `MailLine` (try again later), `MailServer` (it says
  something that makes no sense), `MailRefused` (it does not want this), `MailLogin`, `MailCertificate`. The postman decides by the
  kind what he does next.
- An invitation does nothing before the user pushes a button: no entry, no answer, no word to the sender.
- Other programs send through `lib/hand.omg`. Keep what it takes as it is: the calendar uses it.
- New oddities of real servers belong into `server.py` first, as something that `--without` leaves out or as a mood.
- Suite: `tests/run.sh mail keys`. `tests/mail/window.omg FOLDER OMG-KEYS PICTURES` saves what the window looks like,
  and `sealing.omg` what it looks like with keys.

## Calendar and contacts: `tools/calendar/`, `tools/apps/calendar/`, `tools/apps/contacts/`

[`tools/calendar/README.md`](../../tools/calendar/README.md) lists the parts and the rules, and [ADR 56](../adr/0056-calendars-are-files-that-programs-share.md) says why
they are cut like that.

- **Never near an account of a person**, as with mail. `sync_test.omg` runs against any server of your own; Radicale and Xandikos come
  with `pip`, SabreDAV with `composer`.
- Read the RFC before you change a rule: 5545 (events), 5546 and 6047 (invitations), 6350 (cards), 4791, 6352 and 6578 (servers), 6638 (the times of others).
  `tests/calendar/compare.py` says where two other programs see it otherwise.
- A change is made in the lines of a file (`ical.set`, `card.with`). A new file made out of our fields would lose what others have
  put there.
- Only `service.omg` talks to servers. A window that waits for one is a mistake.
- Times are `{wall, zone, day}`: what a clock on the wall shows, whose clock, and whether only the day counts. `zone.moment` makes ms of
  them. Never add 86,400,000 ms for a day.
- Every rule and every text of a file can come from somebody who means harm: count the steps, and show texts with `as_is`.
- The mail program uses `invite.omg` and `book.omg`, the desktop's bar `omg-agenda --glance`. Keep what they take and give.
- Suite: `tests/run.sh calendar`. After a change in the windows let somebody do anything in them:
  `HOME=/tmp/empty OMG_FONTS=tools/draw/fonts ./window_test FOLDER --random SEED 2000`.

## The editor vi: `tools/vi/`

- One record in `state.omg` is what all parts share. The text changes only through
  `set`, `add` and `cut` of `text.omg`, or `u` and the marks go wrong.
- When a key or a command does something else than people expect, look at what vim
  does, add the line to `tests/vi/cases.txt` or `commands.txt`, and then repair it.
  `tools/vi/README.md` lists what is different on purpose.
- `tests/unix/terminal.omg` is a person at a terminal: use it for every program
  that takes the whole screen.
- Suite: `tests/run.sh vi`.

## git: `tools/git/`

- The git of the machine is the judge: `tests/git.sh --system NAME` plays a script
  with it and with ours. Before repairing something, write such a script; one line is
  one bash, and only the folder stays from line to line.
- Read `NAME.differs` before you commit it. It is for words of our own and for
  places where git 2.43 is wrong, not for what is not done yet.
- Never copy from git's source or its tests: they are under the GPL. Its formats
  and protocols are described in its documentation.
- An option that is not known has to be refused. Taking it in silence was the mistake
  found most often.
- What a program writes that git starts goes to `say.output()` or `say.errors()`, never to
  `">>/dev/fd/1"`: that opens a file once more, and the two write over each other.
- A setting given with `-c` is in the environment, `GIT_CONFIG_PARAMETERS`, so it holds in
  every program that git starts. `main.omg` starts itself once more for it.
- `git daemon` reads what strangers write: `daemon.omg` checks a path before anything looks
  at the disk, and names in its log cannot steer a terminal.
- Building it takes `omg` ten seconds. `omg --check tools/unix/git.omg` is quick.
- Suite: `tests/run.sh git`.

## The first program of OMG OS: `tools/init/`

Process 1 and the `service` command
([ADR 5](../adr/0005-layout-and-start.md),
[its README](../../tools/init/README.md)). Runs on Linux with
`--root DIR`, which is how the suite tries it: `tests/run.sh init`.

- It must never end and never wait for one service, file or request:
  the only place where it may sleep is the `tcp_poll` in `turn()`.
- Time is `st.now`, which goes forwards only. `time_ms()` is for the
  dates in the logs, because the clock may be set at any moment.
- Something that has to run in the background on OMG OS gets a file in
  `/usr/lib/services`, not a line of code in the kernel.

Names on the network ([`tools/names/`](../../tools/names/README.md)):

- `service.omg` and what is below it never touch a clock or a socket. They
  ask `world`, which is `real.omg` in the program and a made-up network in
  the tests (`tests/names/world.omg`), where a minute is over at once. A new
  idea goes there first.
- What comes from the network is read by the process without rights.
  `front.omg`, which is root, must not look into a message.
- An answer from the network counts only from this network, and never leads
  to an address of this computer itself (`address.omg`, `is_near`, `is_self`).
- The kernel sees that the service runs by the socket at 127.0.0.53:53
  (`dns_own` in `dns.omg`). Nothing has to be told to it.
- Suite: `tests/run.sh names`; between two machines with OMG OS `os-net`.

The time from the network ([`tools/timed/`](../../tools/timed/README.md)):

- `service.omg` and what is below it never touch a clock or a socket. They
  ask `world`, which is `real.omg` in the program and a made-up network and
  computer in the tests (`tests/timed/world.omg`), where a day takes
  milliseconds. A new idea goes there first.
- Everything is measured against `raw`, the counter that nobody sets or
  steers, never against the clock that it is changing.
- A machine in a test must not ask servers in the world. Give its disk an
  `/etc/time.toml` with a server of the test, or give it no network.
- Suite: `tests/run.sh timed`; on OMG OS itself `os-net` and `os-system`.
Printing ([`tools/print/`](../../tools/print/README.md)):

- What a printer sends is not to be trusted: values are read with `ipp.first` and
  `ipp.some`, which look at the type, and never by `[0]`. `parts.omg` feeds it
  thousands of damaged answers.
- Only the sender writes `job.json` once a job is there. Others leave a file
  (`cancel`) and knock at its door.
- A window never asks a printer itself: `task.omg` does it in a second process,
  because one that is switched off takes seconds to say nothing.
- On USB (`usb/`) nothing may wait: `lane.omg` is one state after the other, driven by
  what comes back from `tools/usb/lib/link.omg`. Whoever takes a lane from somebody has to
  leave it clean (`_clean`), or the next program gets an answer that is not its own.
- A new reason why something does not go on is a constant in a list with
  `# say these`, so that the windows can say it in every language. The commands
  are in English.
- Suites: `tests/run.sh print`, `reader` (its script `print`), `edit`, `pictures`.

Scanning ([`tools/scan/`](../../tools/scan/README.md)):

- It shares with printing what is the same: `task.omg`, the names of devices
  (`known.omg`), and the service for USB, which passes on every question in HTTP.
- A scanner that is not told goes on. So a scan always ends with `Job.end()`, also after
  Ctrl+C, and the window sends TERM to the process that scans (`Gentle` in
  `lib/dialog.omg`) and does not kill it.
- Scanners give the same answer for different things (409, 500, 503 and 404 can each mean
  "later"), so `Job.next` looks at the state of the job before it believes one.
- A page stays the JPEG file that came. Do not unpack it to save it.
- A second process meets the scanner that wants a password, and only the window can ask. So what goes
  wrong brings `at {host, port, open}` with it (`with_place` in `lib/dialog.omg`), and the
  window gives the next process the password in `escl.st.logins`, which `fork` hands on.
- `web.omg` believes a certificate that no authority has signed only if `st.knows` says so.
  For printers and scanners that is `tools/print/lib/trust.omg`; do not use it for anything
  outside the house.
- The words on a page are read by `tools/ocr/apart.omg`, which starts the program again as
  `PROGRAM --words`. A program that uses it calls `apart.serve(args)` first of all.
- New oddities of real scanners belong into `tests/scan/scanner.omg` as a mood first.
- Suite: `tests/run.sh scan`. No real scanner was ever near it.

Folders of other computers ([`tools/folders/`](../../tools/folders/README.md),
[ADR 31](../adr/0031-folders-of-other-computers.md)):

- Who answers the kernel never waits for anything but `tcp_poll` in `serve.omg`. A new
  question to the other computer gets a proc for its answer (`then`), also for the error.
- Each `then` is called once. `fuse.omg` stops the program when one is called twice or a number is unknown.
- What the other computer sends is not to be trusted: lengths are looked at before they are
  used (`smb/wire.omg`). `damaged.omg` feeds it thousands of damaged answers.
- Root's part (`root.omg`) must not look into anything that comes from there.
- What the programs say is English and simple, and `window/texts.omg` turns it into the user's
  language. A new sentence gets a line there.
- `tests/folders/calls.omg` makes, moves and removes files at random where it stands. Never
  start it outside an empty directory.
- Suites: `tests/run.sh folders`, `files`, `reader` (its script `network`).

The system monitor ([`monitor/`](../../tools/apps/monitor/README.md)) and
the log viewer ([`logs/`](../../tools/apps/logs/README.md)):

- `system.omg` reads `/proc` and knows nothing of windows, and `tail.omg`
  does the same for logs. Both take a folder to look in, so a test can
  give them a machine and logs of its own.
- The README of the monitor lists every file of `/proc` that it reads.
  OMG OS has to offer the same ones: add to that list when you read more.
- Suite: `tests/run.sh monitor`.

The help ([`help/`](../../tools/apps/help/README.md)) and its pages
([`tools/help/`](../../tools/help/README.md)):

- **A command that gets a new option, and a program that gets a new
  key, gets it in its page as well.** The suite compares the options in
  the pages with the source, both ways round: an option that a page
  names must exist, and a program of the system must have a page.
- `F1` opens the page `programs/NAME`, by the name of the program. Only
  windows that are shown with `run()` have it: login screens call
  `start()`, and must not start programs.
- Suite: `tests/run.sh help`.

The picture viewer ([`pictures/`](../../tools/apps/pictures/README.md)) and
the calculator ([`calculator/`](../../tools/apps/calculator/README.md)):

- Work that takes longer than a frame goes to another process, or the
  window stands still. The picture viewer starts itself again for that
  (`read.serve(args)` comes first in `main()`) and reads the pixels from
  a pipe. A test program that uses it does the same.
- The calculator's numbers are fractions of `tools/lib/big.omg`. Every
  result says whether it is exact, and what is shown must never claim
  more: `=` or `≈`.
- An error with a sentence for people is raised with `raise("...")`, and
  shown without its kind (`pages.plain`). Any other kind of error that
  reaches the window is a mistake in the program, and the tests treat it
  as one.
- Suites: `tests/run.sh pictures calculator`.

The music player ([`music/`](../../tools/apps/music/README.md)):

- What plays is a process of its own (`player.omg`), and the window talks to it
  in lines of JSON. A new order goes into `act()`, what the window has to know
  into `state_of()`, and both must work with messages of an older or newer
  program.
- `engine.omg` decides what is heard. Its tests use a loudspeaker that notes
  every sample: run `music_test FOLDER --engine SEED STEPS` after a change.
- Paths go through `tools/apps/files/sys.omg`, not `std/path`, which takes a
  backslash in a name for a slash.
- A format is added in `tools/audio/`; the player asks `audio.ENDS` which files
  are music. Its endings also go into `tools/apps/files/kinds.omg`, and its type
  into `music.desktop`.
- Suites: `tests/run.sh music audio`.

The film player ([`films/`](../../tools/apps/films/README.md)):

- `engine.omg` keeps pictures, sound and subtitles together and has no window. The
  sound is the clock, so it is written without gaps. A packet is unpacked once and
  never again: what comes out depends on those before it.
- The pictures come from a process of its own (`decode.omg`). Those of a megabyte and
  more lie in shared memory, of which there are six places: whoever takes a picture out
  of `ready` has to give it back (`give_back`), or the decoder waits for ever. Smaller ones
  come through a pipe that holds 64 KB: once one has begun to come it is waited for.
- Its tests have films that say by themselves which picture and which sample belongs
  to a moment, and a clock of their own (`decode.clock`): run `films_test FOLDER
  --engine SEED STEPS` and `--random SEED STEPS` after a change.
- A new picture goes to the window with `win.show_loan`, or `win.show_pixels`. Whatever lies over it has
  to be known: a layer of the toolkit is, a widget is not (`screen.under`).
- Suites: `tests/run.sh films video`.

The program for Game Boy games ([`gameboy/`](../../tools/apps/gameboy/README.md)):

- It has nothing of the emulators in it: what a console does belongs into `tools/gb/`,
  and `machine.omg` is the only file that calls them. Both keep their game in their
  module, so there is one console in a process.
- `engine.omg` decides when a picture comes and when a save goes to the disk. It asks
  `self.clock()` and a `Speaker`, which the tests replace.
- A game's save must be the old one or the new one at every moment: write files only
  with `keep.write_whole`.
- Suite: `tests/run.sh gameboy`.

The installer ([`installer/`](../../tools/apps/installer/README.md)) is
only the window. `omg-install --talk` does the work as root and must
never trust it: whatever has to be checked before a disk is erased is
checked in `tools/os/install/talk.omg` or below. Suite: `installer`.

## A try from a stick

`tools/os/stick/` makes a USB stick that starts OMG OS on somebody's computer without
writing to it (ADR 38, and its README). Things to know before you change the kernel:

- `guest_on` says that the system is such a guest. A new way to write to a disk has to ask
  `guest_may_write`, one that reaches registers `guest_may_poke`.
- The kernel's log goes into a report that people give away: no serial numbers, no names of
  volumes, no whole addresses of cards when `guest_on` is set.
- Suites: `os-stick`, `tryout`.

## Batteries and lids: `tools/power/`

`omg-power`, a service that runs the AML of a computer's ACPI tables
([its README](../../tools/power/README.md)). Suite: `tests/run.sh power`.

- ACPICA, the interpreter of Linux, decides what is right, also where it
  differs from the specification: firmware is tried with that one and
  Windows only. `iasl` and `acpiexec` (package acpica-tools) are the
  reference for `tests/power/language.asl`, a Linux in QEMU with
  `-acpitable` for `batteries.asl`.
- Tables are not to be trusted. Whatever goes wrong in one is an error
  whose name begins with `AE_`, sizes have a limit (`MOST`), loops an end.
  `tests/power/hurt.omg` damages tables at random: run it with more
  rounds after a change to the interpreter.
- A method can tell something about the device that is being asked just
  now. So what devices say is kept, and looked at when nothing runs any
  more (`follow` in `machine.omg`), or it goes round in circles.

## Touchpads: `tools/touchpad/`

`omg-touchpad`, a service that drives the touchpads of notebooks
([its README](../../tools/touchpad/README.md),
[decision](../adr/0044-touchpads-as-a-program.md)). Suite:
`tests/run.sh touchpad`.

- Touchpads of ELAN send one finger in each message, so a movement of two
  fingers is several messages (`frames.omg`), and only the first of them
  says how many there are.
- A write of settings has the length that the description gives, with the
  bits that mean nothing. One byte less, and a touchpad may ignore it.
- Some do not answer at all when they have nothing to say. That is no
  error, and buttons have to be let go meanwhile (`turn` in `pad.omg`).
- `tests/touchpad/hurt.omg` damages descriptions at random: run it with
  more rounds after a change to `reports.omg`.
- No descriptions of real touchpads are in the repository.

## Reports of crashes: `tools/crash/`

`omg-crash`, a service that makes a report of what the last kernel has left
in `/sys/fs/pstore`, and the command that shows them ([its
README](../../tools/crash/README.md)). Suite: `tests/run.sh crash`; that the
kernel leaves something is in the part `panic` of `os-boot`.

## Cameras and phones on USB: `tools/usb/`

- `raw/talk.omg` (`omg-usb-talk`, raw mode) is between a device in
  `/dev/bus/usb` and two pipes. `lib/link.omg` has the other end of them,
  `lib/devices.omg` which devices there are, `lib/ptp.omg` the language of
  cameras (PTP) and phones (MTP), `lib/media.omg` their files by path.
- Nothing in `lib/` waits: `wants()` says for what, `turn(r, w)` goes on.
- After an error in the middle of something, nobody knows what the device has
  done. So whatever was in memory about the folders in question is marked
  doubtful and asked for again. Whoever adds a request has to do the same.
- Checking a change: `tests/run.sh usb` (devices that do not exist, in all the
  ways in which real ones are odd, and random programs), and the part `phones`
  of `tests/os-boot.sh`. Docs: its [`README.md`](../../tools/usb/README.md),
  [`tests/usb/README.md`](../../tests/usb/README.md).

## Webcams: `tools/camera/`

`omg-camera` is the window, and the command when it is called `camera`
([its README](../../tools/camera/README.md)). Suite: `tests/run.sh camera`, with
cameras that do not exist. The part `webcam` of `tests/os-boot.sh` has one of them
at the kernel.

- `lib/uvc.omg` reads descriptors, `lib/camera.omg` speaks with the camera and never
  waits, `lib/view.omg` is the window. Pictures are put together in
  `tools/usb/raw/talk.omg` (`film`), which `tests/usb/films.omg` tries.
- What a real camera does and ours does not belongs into
  `tests/fixtures/os/usb_webcam.omg` first, as a new mood.
- What `camera.omg` says goes to the command as it is; the window has whole sentences
  for each of them in `WHY` (`lib/view.omg`), and the suite `lang` compares the two.

## Wireless networks: `tools/wifi/`

`omg-wifi`, a service that drives an adapter on USB, joins networks and gives
the kernel a network card ([its README](../../tools/wifi/README.md),
[ADR 0037](../adr/0037-wifi-as-a-program.md)). Suite: `tests/run.sh wifi`.

- Whatever comes through the air was sent by a stranger. Lengths are checked
  before anything is read, and what does not fit is dropped without a word.
- Nothing in `lib/` waits or asks for the time except through `lib/jobs.omg`:
  the tests have a clock of their own (`tests/wifi/world.omg`).
- The station is a program without rights (`lib/apart.omg`,
  [ADR 50](../adr/0050-what-strangers-send-has-no-rights.md)). The service does not believe what it
  says: whatever is new there needs a check of its form in `Front._read`.
- "The password is wrong" may only be said when the access point has
  acknowledged our proof twice and did not go on. Frames get lost, and a
  network with a wrong password is left alone for up to ten minutes.
- A key is put in once, or its numbers begin again and give the frames away.
- Nobody has tried it with a real adapter on USB. `tests/fixtures/os/usb_wifi.omg`
  imitates one so well that Linux's driver works with it. When a driver does
  what a real chip would not survive, it writes a line with `complaint:`.
- `client.omg` is for all programs that want to know or do something, also
  the desktop (`tools/desktop/wireless.omg`, for the bar and the settings).

## Bluetooth: `tools/bluetooth/`

`omg-bluetooth`, a service with keyboards and mice, for adapters on USB
([its README](../../tools/bluetooth/README.md),
[ADR 0068](../adr/0068-bluetooth-in-two-programs.md)). Suite: `tests/run.sh bluetooth`.

- It is built like Wi-Fi: a program without rights reads what strangers send
  (`lib/apart.omg`), and the service checks each of its messages. It never gets
  a key. A new command for the adapter has to be in the table there.
- Nothing in `lib/` waits or asks for the time except through
  `tools/wifi/lib/jobs.omg`.
- Lengths that come from the air: take a part with `hci.part`, which raises when
  it is not all there. A slice (`b[4:8]`) is cut silently.
- `tests/bluetooth/devices.expected` is a story of what happens. Write it again after a
  change that is meant, and read the difference. Then
  `hostile.omg SEED 45` with a few new seeds.
- Our imitated devices agree with us also where both are wrong. What concerns
  the protocols is tried against Bumble too
  ([how](../../tests/bluetooth/README.md#against-bumble)).

## Game Boy, Game Boy Color & Game Boy Advance emulator: `tools/gb/`

`omggb.omg` (unified CLI + 59.73 FPS GUI/audio/TCP Game Link frontend),
`ui.omg` (zero-dependency desktop GUI: top menu bar, `File > Open ROM` /
`Load BIOS` file browser, 5-slot save-state menus, DMG palette swatches,
ROM Info/Controls/About modals, status bar, integer/LUT viewport blitter),
`core.omg` (full Sharp SM83 CPU — all 512 opcodes, `DAA`, `EI` delay,
`HALT` bug, GBC double speed — cartridge chips with clocks, tilt, rumble
and camera, Timer, DMA/GDMA/HDMA, DMG+GBC PPU, 4-channel stereo 44.1 kHz
APU, `"OGBS"` save states),
`gba_core.omg` (full ARM7TDMI ARM+THUMB CPU, built-in HLE BIOS with
IRQ/IntrWait stubs & LZ77/Huff/RL/Affine/MidiKey2Freq SWIs + optional
`--bios`, 4 DMAs, 4 Timers, Modes 0–5 PPU with affine/sprites/windows/blending,
Direct Sound DMA FIFO + PSG APU, SRAM/Flash64/Flash128/EEPROM, clock and
sensors, `"OGAS"` save states), `asm.omg` & `gba_asm.omg` (two-pass SM83 and
ARM/THUMB assemblers), `demo.omg` & `gba_demo.omg` (bundled playable
games **"STAR BOY"** for GBC and **"HYPER STAR ADVANCE"** for GBA),
`png.omg` (standalone PNG encoder) and `roms.omg` (games in ZIP files; only the
handheld's program uses it so far).
`png.omg` (standalone PNG encoder), `patch.omg` (IPS, UPS and BPS changes to a
game), `cheats.omg` (codes that change a game while it runs), `blend.omg` (mixes what
flickers) and `history.omg` (the last minutes of a game as saved states, to go back in).
The last two know nothing of the consoles and are for every program that plays games.

```sh
bin/omg --build tools/gb/omggb.omg omggb
./omggb --demo                                         # play bundled STAR BOY (GBC)
./omggb --demo-gba                                     # play bundled HYPER STAR ADVANCE (GBA)
./omggb game.gba                                       # auto-detect .gb / .gbc / .gba ROM
./omggb --demo-gba --frames 60 --screenshot shot.png   # headless 240x160 screenshot + CRC
```

Suites: `tests/run.sh gb` (SM83 hardware test ROMs via `tests/gb/verify.omg`
+ STAR BOY + two-process TCP Game Link Cable) and `tests/run.sh gba`
(ARM/THUMB hardware test ROMs via `tests/gb/verify_gba.omg` + HYPER STAR
ADVANCE + `omggb` GBA CLI/auto-detect). What passes of the free test ROMs
is in `tools/gb/ACCURACY.md`; `tests/gb/test_roms.py` runs those for the
Game Boy (they are not in the repository), and `tests/gb/run_rom.omg` plays
any ROM without a window and writes its pictures and sound. A change to a
core must not lose any of them. `tests/gb/broken.omg SEED ROUNDS [ROM...]`
damages ROMs, saves and saved states, writes any value to any register, and
must find no error.
`tests/gb/random_code.omg SEED ROUNDS` runs random ARM and THUMB code on the
fast path of the GBA's processor (`cpu_run`) and in single steps
(`exec_arm`, `exec_thumb`): a change to an instruction goes into both. Docs:
`tools/gb/README.md`.

## Bare-metal 64-bit x86-64 operating system: `tools/os/`

`build_os.omg` emits a 16→32→64-bit BIOS+VBE bootloader, compiles the
raw-mode OMG kernel modules in `kernel/` (`DEFAULT_KERNEL_PARTS` in
`build_os.omg` lists them in their order, and the table in `tools/os/README.md`
says what each is for) via
`native-x64.generate_bare()`, formats a persistent
OMGFS 3 partition with a few files on it, packs the same kernel
with the UEFI loader (`efi/loader.omg`, raw mode too) into a `BOOTX64.EFI`
on a FAT16 partition, and writes bootable
`.img` (QEMU / real hardware) and Microsoft Fixed `.vhd` (VirtualBox /
Hyper-V) disk images with zero external tools. The OMG-OS 2.0 kernel runs
its own page tables (nothing writable is executable, guard pages below
every stack, a faulting task is ended), 8259A PIC + 256-vector IDT + 100 Hz PIT preemptive
multitasking on up to 16 processor cores (one kernel lock that goes with the
interrupt flag, see `docs/adr/0006-several-cores.md`: use `hal_irq_save`,
`hal_irq_restore`, `hal_irq_off` and `hal_irq_on`, never `__cli` and `__sti`), E820 PMM + coalescing heap, real CPUID + PIT/RDTSC MHz
calibration, PCI bus scanner, HD Audio, USB and Sound Blaster 16 sound with a
4-voice synthesizer (+ PC speaker fallback), PS/2 and USB (xHCI) keyboards
and mice, CMOS RTC, ATA PIO, AHCI (SATA), NVMe and USB disks + OMGFS,
and a console on the screen. The desktop and its applications are programs.

```sh
bin/omg tools/os/build_os.omg omgos                    # builds omgos.img + omgos.vhd
tools/os/run-qemu.sh omgos.img                         # boot in QEMU (with -device sb16)
powershell -File tools/os/run-vbox.ps1 -VhdPath omgos.vhd  # boot in VirtualBox (with SB16)
```

Suite: `tests/run.sh os` (binary verification of MBR, Stage 2, kernel,
OMGFS 3 and its files, the UEFI partition, `image.omg`, VHD checksum, `run-qemu.sh -device sb16`
& custom `--kernel`; set `OMG_OS_LIVE_BOOT=1` on Windows with VirtualBox
for a live headless boot + COM1 self-test check covering CPUID/MHz, PCI,
PIT preemption, SB16 DMA, `fib.omg` & `sysinfo.omg`, and PNG capture).

It also runs ordinary compiled programs in ring 3: the ELF files that
`omg --build` writes for Linux, unchanged. `kernel/syscall.omg` answers the
Linux system calls that `src/runtime/x64/linux.omg` makes, so a new system
call there needs one here too, or the builtin that uses it fails on OMG-OS.
`build_os.omg --add <file>` puts a program on the disk image, and
`tools/os/programs/` holds the ones every image has.

Linux is the reference for system calls. `uproc.omg`, `ulocal.omg`,
`ulinux.omg`, `ulinks.omg`, `usignals.omg`, `uavx.omg`, `ujobs.omg`,
`uusers.omg` and `ucores.omg` in
`tests/fixtures/os/` make them in raw mode, right and wrong ones, and print what comes back; `tests/os-boot.sh` runs the same executables (made by
`omg --build --raw`) on Linux and on OMG-OS and wants the same output. Add a
line there for each new call, and an entry in the table of `ustorm.omg`, which
makes random calls from several programs at once (`ustorm <seed> <rounds>`).
`ubench.omg` measures how long calls take, on Linux as well. `uscreen.omg` is the same for the screen, the
keyboard and the mouse as files; a Linux without a screen cannot run it, so
`uscreen.expected` has what it must print. A new file of the kernel's needs its
name in `dev_find` or `text_write`, and in `listed()` in `listing.omg`.
`uinfo.omg` checks `/proc` and `ukmsg.omg` the kernel's log. A
call that opens or changes something has to ask `users.omg` whether the
program may: `fs_may` for an entry of the filesystem, `user_may` for anything
else with an owner, and `user_can` in `privileges.omg` for the single right
that Linux wants for it (`CAP_NET_ADMIN` for the settings of the network and so
on). `user_is_root` is only for what has no right of its own. Nothing may ask
whether the user is 0: a program of user 0 can have given its rights up, and
one of another user can have kept some. `tests/os-net/ucaps.omg` tries each
right alone with 45 things that need one. In the
kernel, whatever can make a descriptor ready for `poll` calls
`poll_wake_at()` with the object it happened to, and `poll_ready` in
`syscall.omg` says what it is ready for. `poll_object` in `epoll.omg` has the
objects of every kind of file: only their events are looked at, so a change
without `poll_wake_at()`, or with an object that is not there, is never told to
a program that waits with `epoll`. `poll_wake_for()` says that something is only
news for readers or for writers. A call that waits for something other than a disk stops when `called_away(p)` says so,
and returns what it has done so far or `CALL_AGAIN` (`signal.omg`), or a
signal would not get through to the program.

Time is `timing.omg` (`clock_raw_ns`, a straight line over the time stamp
counter that is compared with the ticks), `pmtimer.omg` (how fast that counter
goes, by the timer of ACPI), `walltime.omg` (`clock_ns`, `wall_ns`), `adjtime.omg`
(steering it) and `vdso.omg` (the page from which programs read it without a
system call). A clock may never go back, on no core and neither between a page and a
call, so whoever changes how one goes calls `vdso_close()` first: it says up to
where programs can have read. `pit_ticks` can go up by 100 at once, or not at all
for a while, so it is compared with `>=`, and `clock_tick_of(ns)` says which
tick a moment of `clock_ns` is. After a change run `tests/os/timing.omg` (`tests/os.sh`
has the command) and the parts `clock` and `rest` of `os-boot`.
`tests/fixtures/os/uvdso.omg` also runs on Linux, but `uvdso all` and `uvdso set`
only in a virtual machine: they set the clock.

The console is `kernel/vt.omg` (the screen and the escape sequences, with no
drawing in it), `console.omg`, which has the commands and draws the characters
that have changed, and `draw.omg` for the letters. It is all the kernel shows:
what people use are programs (`tools/desktop`). With `console=serial`
every finished line goes to COM1 as `[TERM] ...`, and F12 prints the whole
screen as `[SCREEN] ...`, which is how `osb_look` in `tests/os-boot.sh` sees
what a full-screen program has drawn.

Sound is `pcm.omg` (the cards, each with a ring of samples), `hda.omg` and
`usb_sound.omg` (the drivers, both fed by the timer tick), `sound.omg`
(`/dev/dsp`) and `synth.omg` (the kernel's own notes). USB sound is tested with
`tests/fixtures/os/usb_card.omg`, which imitates devices for QEMU, and
`tests/os/usb_sound.omg`, which runs the driver on Linux with damaged ones.

USB devices that a program drives itself (`/dev/bus/usb`) are `usb_files.omg`
(the transfers), `usb_iso.omg` (those of webcams, a packet in each interval),
`usb_calls.omg` (Linux's `ioctl` calls) and `usb_tree.omg`
(`/sys/bus/usb` and news). A program and the USB task work on the same lines of
transfers, and a device can go at any time, so after a change run
`tests/os/usb_files.omg` (`tests/os.sh` has the command that builds it) with some
100,000 rounds: it has a controller that is imitated down to the records in
its rings. `tests/fixtures/os/uusb.omg` runs on Linux as well, with the device
that `usb_thing.omg` imitates.

The network is `random.omg`, `pci.omg`, `e1000.omg` and `igb.omg` (Intel),
`realtek.omg`, `virtio.omg` (what all virtio devices share),
`virtio_net.omg`, `usb_net.omg` and `usb_rndis.omg` (adapters on USB, which come
and go: the USB task takes them on), `card.omg` (a driver is a row of procs
there; it finds the cards and passes calls on to the one in use), `net.omg` (the task that
does all the work on packets, and the lock), `ifaces.omg` (the cards that there are:
the machine itself, the real one, and those that programs have made), `routes.omg`,
`routes6.omg` and `rules.omg` (addresses, and which way a packet goes),
`ip.omg` (ARP, IPv4, UDP),
`sockets.omg` (the tables in which a socket is found by its port or by both ends),
`icmp.omg` (ICMP, and who is told that a packet did not arrive),
`ip6.omg`, `nd.omg` (IPv6: own addresses, routers, neighbours),
`groups.omg` (multicast: who has joined what, IGMP and MLD),
`frag.omg` (packets that arrive in pieces, of both kinds),
`tcp.omg`, `tcp_memory.omg` (buffers that grow), `tcp_cookie.omg` (calls that
nobody has to remember), `tcp_loss.omg` (what is lost), `tcp_rate.omg` (how much
may be on its way: CUBIC, NewReno), `tcp_bbr.omg` (BBR, the other way to find that out),
`tcp_speed.omg` (how fast data arrives), `tcp_pace.omg` (how fast it goes out),
`tcp_stamps.omg` (time stamps), `dns.omg`,
`dhcp.omg` and `netcfg.omg` (the address, from `/etc/network` or DHCP),
`firewall.omg` (the rules in `/etc/firewall`; `tools/lib/firewall.omg` reads
the same file for programs, and `tests/os-net/lines.omg` holds both to the
same meaning of a line);
`netlink.omg` and `netif.omg` answer programs that ask about all of this, `netset.omg`
changes it for them and `news.omg` tells them; `tun.omg` is `/dev/net/tun`, with which
a program is a network card itself (`net_hands_off`: the kernel leaves `eth0` to one);
`syssock.omg`, `sockmsg.omg` and `sockopt.omg` give it to programs. An address is 16 bytes in memory, passed as
a pointer, and an IPv4 address starts with `::ffff:` (`addr_v4`,
`addr_set_v4`); only ARP, DHCP and the settings have IPv4 addresses as numbers.
All of it runs under `net_lock`, and nothing sleeps while it holds that. When the computer sleeps, `net_rest` turns the card
off and `net_wake` on again (`net.omg`). `pit_ticks` and `cycles_awake` leave that time out,
and so does TCP; what others have granted for a time goes by `net_life`, which counts it.
TLS stays in programs:
`tools/os/programs/fetch.omg` uses `tools/browser/net.omg`. In
`tests/run.sh os-net` an OMG program is the other end of the network cable
(`peer_frag linux` can be that for a real Linux too, to see whether its checks are right),
`tests/os-net/usb_adapter.omg` is an adapter on USB with such a cable,
and `tests/os-net/usys.omg` makes the same socket calls on Linux and on
OMG-OS, whose answers must be the same. `usys 6` does that with IPv6. A Linux in
a container often has none, so what Linux 6.8 answers is in
`usys6.expected`; to make it anew, run the program on a Linux with IPv6 and
`ulimit -n 64`. `umsg.omg` does the same for messages and options, `uicmp.omg`
for `ping`, `traceroute` and lost packets, `urights.omg` for open files that go through
local sockets, `upackets.omg` for the kinds of those that keep messages apart, `unet.omg` for
questions about the cards and the tables in `/proc/net`, `uroute.omg` for the
questions of `ip` and `getifaddrs`, `ulong.omg` for datagrams that are longer than a packet, `ucounts.omg` for the counters
in `/proc/net/snmp`, `usettings.omg` for the settings in `/proc/sys/net`,
`uraw.omg` for raw sockets, `ustamps.omg` for time stamps in TCP, `uports.omg` for who may have which port, `uways.omg` for how TCP finds its speed (cubic, reno, bbr), `uframes.omg` for those that see whole frames
(`AF_PACKET`)
`ucard.omg` for what ethtool and `/sys/class/net` say, `utun.omg` for `/dev/net/tun`,
`uoutside.omg` for a program that is the computer's connection (there Linux has nothing to say),
`uchange.omg` for changing cards, addresses, routes, rules and neighbours and for hearing
of it, and `uscope.omg` for addresses that every line has (`fe80::`); what Linux 6.8
says to them is in the `.expected` files. `uhear.omg` and `peer_hear.omg` look whether a
card shows a program what is for other machines.

The filesystem, OMGFS 3, is described in `tools/os/OMGFS.md`, and is there three
times: in the kernel (`kernel/fstree.omg`, `fsfree.omg`, `fsents.omg`,
`fsdisk.omg`, `files.omg`, below `fs.omg`), in `tools/os/omgfs.omg`, the same
format in ordinary OMG for `build_os.omg` and `image.omg` (which copies files
in and out of an image and checks it), and in `tests/os.sh`, which only reads it
and is written from the description. A change to the format goes into all of them,
and a new bit into one of the three sets in the superblock. The rule that keeps it
safe is that nothing in use is written over and that the state is written last,
after a flush, and is on the disk before anything that it no longer leads to is
used again. `tests/os/files.sh` runs the kernel's code as Linux programs against a
model: power cuts at every write, disks and memory that fail, disks made to do harm.
`tests/run.sh os` does a short round; after a change run it with `10` as well (the
command is at the top of that file).

Other volumes are mounted in its tree (`kernel/mount.omg`). A file or directory
is known by a node number, the volume shifted left by 48 bits plus its number in
that volume, so code outside `fs.omg` asks `fs_vol_of(node)`,
`fs_name`, `fs_mode`, `fs_up` and so on, and does not take `fs_vol` for
granted. FAT (`kernel/fat.omg`) has no copies to fall back on, so what keeps it
safe is the order of writing, given at the top of that file. exFAT is a FAT volume
whose `FV_BITS` are `XF_BITS`: `fat.omg` calls `kernel/exfat.omg` where the two
differ, so a change to one is a change to both. `tests/os/fat.sh`
runs the same code as a Linux program on disk images, cuts the power at random
places and has `fsck.fat` or `fsck.exfat` judge the result (`tests/run.sh os`); it
needs `dosfstools` and `mtools`, and for exFAT `exfatprogs` and `sleuthkit`.
`fsck.exfat` does not look at the map of clusters in use; `tests/os/exfat.sh` does.

What each kind of volume does itself is a table of procs (`kernel/kinds.omg`). One
kind has a program behind it (`kernel/fuse.omg`). Its procs cannot wait, because the
caller has the lock of the filesystem. They note what they need to know with
`fuse_ask` and return an error, which has to get back to `syscall_dispatch`: that
waits, and makes the whole call again. So code between the two must not turn an error
into something else, and must not have changed anything by then. `file_move`,
`proc_on_fault`, `proc_exec` and `sys_mmap` wait themselves. Tasks of the kernel get
the error and nothing more. What a call has learned stays until the call is over
(`ask_learns`), however little room there is, or it might never end.
A change is asked for with `fuse_do` (`kernel/fuse_change.omg`), and the call must be
over with its answer: what it does after that is done once more if anything asks again.
What it has made or opened by then waits in its `Request` (`fuse_mine`, `fuse_opened`).
What the program says to a change is taken into what is known in `answer_change`
(`kernel/fuse_dev.omg`), because whoever wanted it may be gone.
`tests/fixtures/os/ufuse.omg` tries reading, `ufwrite.omg` writing, both on Linux as
well; they are in the part `foreign` of `tests/os-boot.sh`. `tests/os/fuse.omg` makes
calls at random in a Linux program with the same code, against a program that lies, and
`tests/os/changes.omg` compares each call with an ordinary filesystem and with what the
server has. After a change run both with other numbers and more rounds:
`fuse 100000 6000`, `changes 100000 5000`, and `changes pairs 0 1` for all pairs of calls
that can meet.

When a volume goes, programs that are in one of its directories, or have one open, get
`FS_NOWHERE` for it (`proc_dir_gone`), where everything is an error. They must never get
another directory instead: a program that removes files would go on there.

A stick is mounted as soon as it is plugged in, so whatever is on it may have been
made to do harm, and it can say something else each time it is read. A number from a
disk is checked where it is used and not only where it was read first; nothing goes
as deep, takes as much memory or runs as long as a disk likes; and no name with a
slash, and no `..`, gets into a table. `tests/os/hostile.omg` tries that in the same
program, whose memory ends where an allocation does: `fat hostile IMAGE SEED CHANGES`
for random damage with its checksums made right again, `fat worst IMAGE` for disks
that are as bad as we could think of. Try a change to these files with a few thousand
seeds.

The installer is `tools/os/install/` (its README has the layout of an
installed disk and the rules that keep other disks safe). On every system but
OMG OS it may write to ordinary files only: keep it that way, and let nothing
but `targets.omg` open a file for writing. Never try it, or a test of it, on a
device that exists. On OMG OS it writes to `/dev/sdb` and the like, which are
`kernel/blockdev.omg`; that asks for every write whether something on the disk
is in use. Stage 1 and 2 in `build_os.omg` serve the image and an installed
disk alike, so a change to either wants `tests/run.sh os-boot` with all parts.

Beside another system (ADR 29) the installer may write to the free space it was
given and to the two copies of the partition table, and to nothing else.
`beside-rules.omg` compares every byte of the others after each write that fails;
a change to `engine.omg` or `table.omg` has to pass it. The place where OMG OS
begins is `disk.place`: use `start_first`, `efi_first` and `files_first`, not the
numbers of a whole disk, and never assume that the files are on partition 3.
`tools/os/firmware/` is the list of systems in the firmware, which the kernel reads
and writes through `kernel/efi.omg`. Never run either against the firmware of the
computer that you work on: on any system but OMG OS both refuse.

`tools/os/foreign/` reads the disks of Windows and Linux: ordinary programs
(ADR 30) that answer FUSE, the protocol of Linux. Whatever such a disk says may
be a lie: check every number before it is used, and end with a `panic` that begins
with `damaged:`. Never give zeros for contents that cannot be read. Suite:
`foreign`, which works without OMG OS; `tests/foreign/make.sh` makes its disks.
`open.omg` finds what is inside of what (LUKS, LVM, BitLocker) and asks for a key,
which must never be stored, logged, or put into arguments. Change a format
only with a disk of the real system beside it, and say in the README what was tried
and what was not.

Updates are `tools/os/update/` (ADR 12). What chooses between the two systems of
a disk is written twice, `build_chooser` in `build_os.omg` for a BIOS and
`efi/chooser.omg` for UEFI: change both, and the table in `osb_part_choose` of
`tests/os-boot.sh`. No update replaces them on disks that are out there, so they
have to go on reading the record as it is. `/bin` and `/usr` of an installed disk
are links into `/system/now`, which `fs_child` in `kernel/fs.omg` resolves.

Encrypted disks are `tools/os/crypt/` and `tools/os/unlock/` (ADR 15, which says
what was checked and that nobody outside reviewed it: keep that true). The kernel
only has AES and knows keys, `kernel/crypt.omg`; the header, passwords and the
screen are programs. AES exists twice, `tools/lib/aes.omg` (with `xts.omg` and `cbc.omg`) for programs and
`kernel/aes.omg`, and `tests/os.sh` compares them. The format is LUKS2, so try a
change to `luks.omg` with `cryptsetup` (`apt-get install cryptsetup-bin`), in both
directions. `unlock.omg` runs before there is a system: it may use only what is on
`unlock.img` (`[asks]` in `system.toml`), which has to stay below 4 MiB.

After any change under `tools/os/kernel/`, run `tests/run.sh os-boot os-net`
(about two minutes): it boots the image in QEMU and reads the kernel's
self-test verdict from COM1. It needs `qemu-system-x86_64`
(`apt-get install qemu-system-x86 ovmf dosfstools mtools fdisk cryptsetup-bin exfatprogs sleuthkit`) and skips itself without it. A new
kernel feature gets a check in `kernel_boot_selftest` (`main.omg`), or
in the suite if it has to be driven from outside. Kernel options for
tests come from the command line (`boot_opt("...")` in `hal.omg`).
Docs: `tools/os/README.md`.

The shared files are also the kernel for 64-bit ARM (`kernel/arm`), so run
`tests/run.sh os-arm` too (80 s). Without a compiler for ARM and
`qemu-system-aarch64` it still joins the files and finds a proc that is gone,
has other parameters, or has a name that `kernel/arm` uses for something else.
What only one processor can do belongs into a proc of its own, which
`kernel/arm` can replace: name it in `replaced.txt`.

## Anbernic RG35XXSP handheld OS & emulator: `tools/rg35xxsp/`

`omgos_sp.omg` is **OMG-OS Handheld Edition** (`640×480` IPS), a native
ARM64 Linux (`aarch64-linux-gnu`) handheld shell and integrated **OMG Boy**
GB/GBC/GBA emulator built via `bin/omg --emit-c` and compiled with
`-DOMG_SDL2_HAL="omg_sdl_hal.h"` (which plugs into `src/runtime/omg_rt.h`'s
optional `#ifndef OMG_SDL2_HAL` hook to provide hardware-accelerated SDL2
video, 44.1 kHz stereo audio, and native `ANBERNIC-keys` gamepad support
without affecting default `--target c` builds). Includes an animated
cosmic boot splash + C-major9 chime, `--gen-assets` (`640×480` 24-bit
`bootlogo.bmp`, `bootlogo.png`, `240×180` App Center PNG icons, and
bundled `STAR BOY.gbc` / `HYPER STAR ADVANCE.gba`), `--smoke-test`
(live SDL2 HAL, UI PNG, GB/GBC & GBA emulation, and deterministic save
states), `OMG-OS.sh` and VFAT-safe reversible `OMG-OS_Boot_Logo.sh`
App Center scripts, and `build_and_install.ps1` (fast host-native Docker
`aarch64-linux-gnu-gcc -O2 -mcpu=cortex-a53` cross-compile + live ARM64
verification + optional non-destructive `-InstallDrive` SD deployment).

```sh
powershell -NoProfile -ExecutionPolicy Bypass -File tools/rg35xxsp/build_and_install.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/rg35xxsp/build_and_install.ps1 -InstallDrive I:
```

The same program also runs without Anbernic's system, as the only program
of a card that starts the handheld by itself: `omg_bare_hal.h` and
`omg_bare_first.h` in the place of SDL2, and `card/build.sh` for the whole
image. It runs on a real handheld (what was tried and what was not is in the
README). `card/qemu/` is a model of the handheld for QEMU: it knows only what
somebody wrote into it, so a change of a driver or of the start is not tested
before it ran on the real one.

Docs: `tools/rg35xxsp/README.md`.

## 3D textured FPS engine: `tools/doom/`

**OMG-DOOM: Neon Citadel** (`omgdoom.omg`, `world.omg`, `textures.omg`,
`audio.omg`) is a 100% pure-OMG 3D textured first-person shooter engine
built with first-class OOP (`Entity` → `Enemy` → `Imp` / `CyberDrone` /
`OniBoss`, `Pickup`, `Prop`, `Projectile`, `Door`, `Weapon`, `Player`,
`Level`, `Renderer`, `AudioEngine`). Uses 16.16 fixed-point texture
stepping and SWAR RGB shading to hit **1,310 FPS** headless when built
to native x86-64 machine code (zero C compiler) and **446 FPS** via
`--target c`, with bit-identical `640×400` PPM screenshots across both.
Includes 9 procedural `64×64` textures, perspective floor & ceiling
casting, recessed sliding blast doors, dynamic flickering torch &
muzzle-flash lighting, 23 animated `32×32` sprites, 3 animated weapons,
beveled DOOM HUD + toggleable minimap, and a 22.05 kHz stereo
E1M1-inspired cyber-metal synth + 10 combat SFX (`0.032 ms` per chunk).

```sh
bin/omg --build tools/doom/omgdoom.omg omgdoom
./omgdoom                                      # play interactively (960x600 window + stereo audio)
./omgdoom --bench 600                          # headless 3D + audio benchmark
./omgdoom --screenshot frame.ppm --level 1 --fire
```

Suite: `tests/run.sh apps` (`omgdoom_test.omg`: maps that can be
finished, doors, combat, art, renderer, synth, and seeded random play that
checks nobody ends up inside a wall). A new entity, weapon or map gets a
check there. The window and live sound are not tested automatically.
Docs: `tools/doom/README.md`.

## Full-stack web framework: `tools/pulse/`

**Pulse** (`pulse.omg`, `context.omg`, `router.omg`, `template.omg`,
`orm.omg`, `auth.omg`, `middleware.omg`, `demo_app.omg`, `pulse_test.omg`)
is a complete full-stack web application framework in pure OMG built on
`tools/lib/http.omg` and `std/`. Features fluent `Context` request/response
handling, OOP `HttpError` hierarchy with 422 schema validation, typed
`:id<int>`/`:val<float>`/`*rest` routing with sub-routers and Koa/Express
onion middleware, a Jinja-style SSR `TemplateEngine` (`extends`, `block`,
`super()`, `include`, `if`/`for`, 22+ filters, auto-HTML XSS escaping),
an atomic disk-backed `Database` (via `file_rename`) + fluent `Query`
builder + ActiveRecord `Model`, RFC 7519 HS256 JWT + salted SHA-256
password hashing + HMAC-signed sessions, 8 built-in middlewares (incl.
sliding-window `rate_limit`, `cors`, `bearer_auth`, traversal-safe
`static_files`), auto-generated OpenAPI 3.0.3 `/openapi.json` & zero-CDN
interactive `/docs` explorer, and a zero-socket `TestClient` with Cookie
Jar.

```sh
bin/omg --test tools/pulse                     # runs 119 end-to-end checks
bin/omg --build tools/pulse/demo_app.omg pulse_board
./pulse_board 8090                             # Pulse Board UI + /docs OpenAPI Explorer
```

Suite: `tests/run.sh apps`. Docs: `tools/pulse/README.md`.

## GPU-accelerated 3D OpenGL voxel world engine: `tools/omgcraft/`

**OMG-Craft: Sakura Highlands** (`omgcraft.omg`, `world.omg`, `mesher.omg`,
`gl_platform.omg`, `audio.omg`, `omgcraft_test.omg`) is a real-time
hardware-accelerated 3D OpenGL voxel world engine and interactive
first-person sandbox game written 100% in pure OMG. Calling only built-in
Windows system DLLs (`opengl32.dll`, `user32.dll`, `gdi32.dll`,
`kernel32.dll`) via `std/ffi` and `ffi.Callback` (zero external DLLs,
zero C code, zero `libffi`), it generates a 64×40×64 Sakura Highlands
world (3-tier lantern-lit pagoda, vermilion Torii gate, arched drum
bridge, turquoise lake & waterfalls, 22 sakura trees, floating sky
island, 38 lanterns with 3D BFS light propagation) in ~5 ms, meshes all
16 chunks (~49k triangles with hidden-face culling, 4-corner Minecraft-style
Ambient Occlusion, diagonal flip, and warm lantern lighting) directly into
native `ffi.Buffer`s for `glDrawArrays` in ~41 ms, plays a procedural
22.05 kHz Japanese Hirajoshi pentatonic koto & temple-pad synth with
voxel SFX, and renders live at hardware GPU speed (with an `OffscreenGL`
DIB renderer for headless `960×540` screenshots).

```sh
bin/omg --test tools/omgcraft                             # runs 178 unit & OpenGL render checks
bin/omg --build tools/omgcraft/omgcraft.omg omgcraft.exe
./omgcraft.exe                                            # live interactive 3D OpenGL desktop game
./omgcraft.exe --bench                                    # world, mesher, raycast, GL & synth benchmark
./omgcraft.exe --screenshot vista.ppm --view vista --time sunset --hud
```

Suite: `tests/run.sh apps`. The OpenGL render check runs on Windows only
(CI's `windows-latest` job). Docs: `tools/omgcraft/README.md`.

## Pure-OMG GPT Transformer & Neural Studio: `tools/omggpt/`

**OMG-GPT** (`omggpt.omg`, `tensor.omg`, `tokenizer.omg`, `gpt.omg`,
`studio.omg`, `omggpt_test.omg`) is a 100% pure-OMG Pre-LN multi-head
causal GPT Transformer training & inference engine paired with a live
`960×600` Native Win32 Neural Studio (zero Python, zero PyTorch, zero
NumPy, zero C/CUDA, zero external DLLs). Built on 4×4 register-blocked
SSE2 tensor kernels (`1.50 GFLOP/s` in native x86-64, analytic backprop
verified to `2.34e-09` against finite differences across all 29
parameter tensors), real incremental BPE tokenization, AdamW + cosine
LR schedule, portable IEEE-754 `f32` `.omggpt` binary checkpoints, and
a 4-panel Win32 GDI ClearType dashboard (live loss & perplexity curve,
4-head Inferno causal self-attention heatmaps, top-8 next-token softmax
bars, and live autoregressive generation stream across Haiku,
Shakespeare, and OMG source code). Native x86-64 trains a 67.8K-param
2-layer 4-head GPT at `1,778 tok/s` (7.7× faster than `--target c`) and
generates at `157.6 tok/s`.

```sh
bin/omg --test tools/omggpt                               # runs 117 finite-diff, BPE, GPT & Studio checks
bin/omg --build tools/omggpt/omggpt.omg omggpt.exe
./omggpt.exe                                              # live interactive 960x600 Win32 Neural Studio
./omggpt.exe --train --dataset omg --steps 300 --save omg.omggpt
./omggpt.exe --generate --load omg.omggpt --prompt "proc "
./omggpt.exe --bench
```

Suite: `tests/run.sh apps`. The Neural Studio window check runs on Windows
only. Docs: `tools/omggpt/README.md`.

## Games and examples

`examples/games/` (`snake`, `tetris`, `pong`, `rogue`) use
`stdin_set_raw` and `stdin_read_key`; build them for smooth play.
`examples/*.omg` are short programs, run by `tests/parity.sh` on every
back end: an example that prints something different when built is a
bug in a back end.
