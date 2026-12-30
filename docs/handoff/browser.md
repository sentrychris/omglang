# The browser: where this work stands

As of 2026-12-29. It covers
`tools/browser`, its tests, `tools/lib/keep.omg` and the parts of `tools/draw`
that were made for it (`svg`, `path`, `layer`, `gradients`, `shadows`,
`filters`, `round`, `colors`). How it works stands in
[the guide](../11-browser.md), what it lacks in its
[last section](../11-browser.md#what-is-not-there), and rules for whoever changes
it in [the pages for agents](../agents/big-programs.md). This page has what those
do not say.

## Is it safe to log in to a site?

**Do not promise it.** What such a promise needs is built and tested:

- Certificates are checked with the whole chain, names and revocation (stapled OCSP
  answers and lists), and a server that asked for HTTPS is never asked without it. There is
  no look into transparency logs. All of it: [the guide](../11-browser.md#https).
- Sites are kept apart as the standards say: same origin, CORS, cookies,
  mixed content, `Content-Security-Policy`
  ([17](../adr/0017-pages-kept-apart.md)). `tests/browser.sh` tries to break these rules, one by one.
- Cookies and storage lie in files that only the user can read
  ([20](../adr/0020-what-the-browser-remembers.md)); private windows write nothing.

What is missing, in this order:

1. Nobody outside has reviewed any of it: not the cryptography, not the rules
   about sites, not the JavaScript engine.
2. On Windows a page is not locked in: its process has all rights of the user. On Linux, OMG OS and
   macOS it has none ([49](../adr/0049-pages-without-rights.md)).
3. The AES of scripts (`crypto.subtle`) visits places in memory that
   [depend on its key](../11-browser.md#what-takes-a-time-that-depends-on-secrets). Connections, the curves and RSA
   do not any more. `ciphers.omg` could take the AES of `std/crypto`.
4. Passwords are not stored, and nothing warns of a site that imitates another.

## What came last, and how far it was checked

**Scripts reach into frames of their own site** (T38, 2026-12-29, [63](../adr/0063-scripts-reach-into-frames.md)): `contentDocument`, `parent.foo()`,
`frameElement`, an empty frame that a script writes into. Pages keep a process each; `near.omg` sends every step to the page that has the object, `moved.omg`
takes nodes over, and in the browser `turns.omg` lets one script at a time do so.

- Compared with Chromium: eleven pages `pages/js/frames-near*.html` (objects, lists, functions, errors, nodes that move, documents that are written, events, the
  focus, four pages at once). CKEditor 4.22 and TinyMCE 5.10 and 7.6 in a frame start, and 20 commands give what they give in Chromium, but for
  one that differs without a frame too. They are not in the repository (their licences).
- Pages that lie: `pages/js/lies/near*.html`, 270,000 wishes and 80 series of answers made up at random. Objects that hold one another across pages are
  freed (400 circles in `frames.sh`).
- A review by somebody who had not seen the work found nine mistakes, all repaired; most were things that go wrong half way (a page that
  is stopped, a node that may not stand there). `frames-near-keep.html` and `lies/near-left.html` have them.
- A step costs 0.1 ms. Before you add to that, count the steps: most were questions whose answer never changes (`lasting` in `near.omg`).
- `navigator.product` is "Gecko" and the user agent names neither WebKit nor `rv:`, so CKEditor 4 thinks that we are an old Firefox and refuses. It works with
  `CKEDITOR.env.isCompatible` set by the page.
- Not tried: old logins in frames of real sites, frames in a window on Windows or a Mac.

**Memory of pages** (2026-12-29, T39, [guide](../11-browser.md#a-page-that-wants-too-much-memory)). Before, only scripts had a
limit, asked by the page itself while one ran: 3,000,000 paragraphs made by a script took more than 9 GB when they were laid out. An
answer of 3 MB that unpacked to 3 GB took more than 5 GB of the browser's own process, and with it the window.

- `tests/browser/much.sh` has 22 checks, most of them on Linux only. Eight versions of the browser, each without one of the repairs, fail them, and
  so does the browser from before there was a limit for all frames together.
- Each kind of message that a page can send was sent 1,500 times with texts of 1 MB (by `liar.omg`), and the browser stayed below 60 MB.
- `--memory MB` takes the computer for one with so much, which makes such tests short.
- `history.go(-3)` went back one place only, and of two calls in a row one was lost. Both are as in Chromium now (`pages/js/history.html`).
- Not there: a limit on Windows (a job object could be one) and macOS.

**What a page needs** (2026-12-29, T41, half done). Where it goes was measured by reading `/proc/self/statm` after each step of
`reflow_inner()` in a copy without `confine.now()`. The boxes are the most: a box is a dict with 34 fields and more after layout.

- `reflow_inner()` lets go of the old boxes first (`paint.drop()`, `chosen.forget()`). Whatever keeps boxes from one layout to the
  next has to be emptied there, or a page is in memory twice again.
- The words of a block (`box.items`) are kept for the boxes that came last (`ITEMS_MOST`); the others make them again if they are asked.
- The letters of a text are a byte list when all are below 256 (`letters_of()`).
- HTML standard 4.3 GB before, 2.4 now; ECMA-262 2.6 and 1.5; a long page of Wikipedia 307 MB and 220. Checked with pictures of three real
  pages and nine of the tests, which are the same as before, and with the whole suite.
- Next: a box takes 2.7 KB, and 1.6 with the runtime of the language thread's branch `language-2`, whose dicts are smaller. Dicts that share
  their keys would halve that again (a change in `src/`).
- Seen, not repaired: with its scripts on, the HTML standard is laid out again and again, 15 s each time, at least five times in 100 s. It was so
  before this change, too.

**Pages in frames** (2026-12-29, [53](../adr/0053-a-page-in-a-frame-is-a-page-of-its-own.md)). Each has a process of its own; `family.omg`,
`hands.omg` and `wires.omg` are the browser's side, `framed.omg`, `others.omg` and `posts.omg` the page's.

- Compared with Chromium: what two or three pages say to each other, the order in which frames load, who may lead whom elsewhere, sandboxes
  and rules (`pages/js/frames-*.html`), how frames look under and above other things (`shown/framed.html`), and a user with mouse, wheel and
  keys in frames within frames (`frames.script`, written by `frames.js`).
- Pages that lie, with frames in them and in a frame: four in `pages/js/lies/`. 60,000 messages between pages were spoiled at random, and the one that got them went on.
  That found four mistakes, all repaired: lists without end, holes in arrays, dates out of range, and a download from a frame that was shut in.
- 7,500 frames that came and went left 2 MB in the page around them and nothing in the browser. Pages without frames take as long as before.
- Under Wine the four pages of `frames-*` that print and the picture of `framed.html` come out as in Chromium.
- Not tried: a real payment or login with frames (it needs accounts), frames in a window on Windows or a Mac.
- Differences that are left on purpose: what the mouse does over a frame while a button is held reaches Chromium's page one step later, and
  there keys do not scroll a frame that is out of sight.

**Pages without rights** (2026-12-29). `browser.omg` was cut in two: what holds the user's things stayed
there, all that reads what strangers write went to `page.omg`, which runs in a process of its own.

- All suites of `tests/browser.sh` passed with pages locked in, on Linux. In QEMU with OMG OS the
  scripts with a window ran as well (`windows`, `controls`, `choosing`, `pointing`, `rolling`, `stuck`,
  `trouble`, `saving`). For Windows it was tried under Wine: 130 pages, and a window with a mouse and keys.
- 124 pages and their pictures are the same as from the browser before, byte for byte.
- `tests/browser/liar.omg` takes the page's place and says what it likes. That and two reviews of the
  whole change found 31 faults, which are repaired, nearly all with a test. The worst: a page that is a file could read any other; four
  messages ended or stopped the browser; a page could hear what was pasted into the address bar, and take the
  user elsewhere than where they went; what a page had stored was gone for it after a second.
- Not tried: a Mac with a window, a real Windows, a page of 4K size on a real screen.

Before that, the last large pieces were SVG, flex, grid and tables, boxes that scroll, the
standard's HTML parser, modules, fetch and streams, custom elements and shadow
trees, fonts of pages, forms, and choosing text. The two lines of work (pages, and
text from right to left with choosing) were joined by hand on the last day.

- All suites of `tests/browser.sh` pass on the joined state. 136 pages made up at
  random with flex, grid, tables and floats, in both directions, stand
  as in Chromium.
- **No second reader** has gone through the commits from "boxes that scroll" on. They
  were tested against Chromium, not reviewed.
- Windows of the browser were only tried on Linux with our own X server
  (`omg-desktop --script`). Not on Windows, macOS, or a real screen with OMG OS.
- About 20 live sites were opened with it. They looked as in Chromium but for their
  fonts. nodejs.org and archive.org stop without `Intl`, openstreetmap.org
  without workers.

## Not on main

`Intl` for scripts is half done, on the branch `claude/project-thread-2auooj`
(files `tools/browser/intl/`, `js/lib_intl.omg`, `tests/browser/mkintl.js`).
There: `NumberFormat`, `PluralRules`, `RelativeTimeFormat`, `ListFormat`, `DisplayNames`,
`getCanonicalLocales`. Missing: `Locale`, `Collator`, `Segmenter`, `DateTimeFormat`,
`DurationFormat`, `supportedValuesOf`, `toLocaleString()` and `localeCompare()` through them, tests,
the guide. Dates of scripts are all in UTC; `DateTimeFormat` needs `tools/lib/zones.omg` first.

## Small things that are known and left

- The dialogs for a password (`asking.omg`) and for files (`picker.omg`) are those of the
  toolkit since December 2026 (`panel.omg`). What was chosen of the files is read at once and held in
  memory, 512 MB of each at most.
- Right to left: `<caption>`, how far a box scrolls (`scrollLeft` is below 0 in
  Chromium), equally strong borders that meet in a table.
- With a page enlarged (Ctrl +) background pictures without a size keep their own, and
  some fixed distances of menus and counters stay as they are.
- The Tab key (`reach.omg`) goes through `node.kids`, not through what shadow
  trees show, and radio buttons that belong to a form by `form="..."` count as strangers.
- The marks of "find" do not move with a box that is scrolled afterwards.
- What scripts no longer reach is freed when 100,000 new objects are there, and an element counts as one of them although it takes
  about 4 KB with its style. A script that made 300,000 `<div>` and threw them away had 540 MB at its highest.
- No password for a proxy (407). `showModal()` does not lie above everything.
  No `document.evaluate`, `elementsFromPoint`, `XMLSerializer`.
- Letters are a whole number of pixels wide and not kerned; fonts that write pictures for
  words (Material Icons) show the words.

## Working on it

- `tests/browser.sh` takes some minutes. Two runs at once disturb each other
  (fixed ports `BR_PORT`, `BR_TLS_PORT` at its top): give a second one others.
- For mouse tests, `pointing.script` sends F8 to report the events so far.
  Keep that boundary explicit. With a 60 ms timer, two presses 140 ms
  apart produced separate reports even though they made one double click.
  The expected order of the right-click events is Chromium's on Linux.
- A page's process writes its own error to the browser, which prints it without a window or with `--verbose`: "the page
  has ended: Traceback…". For a debugger or `strace -f` both processes are the same program; the page's
  has `--page`.
- One page: `browser --console --dump --wait 3000 tests/browser/pages/js/NAME.html`, compared
  with `tests/browser/want/js-NAME.txt`. What stands there was printed by Chromium;
  never write our own output there without asking it.
- **Chromium decides.** Pages made up at random found far more than reading the
  standards did. Every kind of thing needs a generator of its own, and every new thing in a
  generator found mistakes. With Playwright installed:

| `tests/browser/` | compares |
| ---------------- | -------- |
| `layouts.js`, `whole.js`, `written.js` | where boxes stand; whole pages, old ones too; lists and counters |
| `ways.js`, `breaks.js` | letters in lines of both directions; where lines end |
| `rolls.js` | boxes that scroll, with a wheel |
| `shown/chromium.js` | pictures of pages |
| `values.js`, `sheets.js` | values of CSS, and style sheets with mistakes in them |
| `sketches.js` | drawings on a `<canvas>`, made up at random, pixel by pixel; `--write` puts Chromium's answers into the suite |
| `texts.js` | HTML with mistakes in it |
| `keys.js` | what is chosen, and keys in fields |
| `letters.js`, `charsets.js` | regular expressions; old encodings |
| `node/run.sh programs 1 20` | scripts made up at random, beside Node and without a page (6,000 programs in 30 seconds): after a change of the engine. Also `calls`, `objects` (properties, freezing, prototypes, proxies), `things` (typed arrays, maps, sets, iterators, dates), `dates` (texts), `written`, `read` |

- Use Liberation Mono at 10 or 20 pixels in pages made to be compared: other fonts have widths in fractions there.
- When laying out or painting raises an error, `trip()` in `page.omg` shows a page that
  says so, and all later measurements of scripts are 0. A test full of zeros has this cause.
- Before a commit: `omg --check` on the changed files and `tests/run.sh lsp`, which finds
  calls with too few arguments and writes to imported modules.

## Traps that cost hours

- `==` on dicts compares what is in them. Two nodes are the same when their `nid` is.
- Values that refer to each other in a ring are never freed. A box names the one around it by number.
- An imported module is a frozen copy: ask for what changes through a proc.
- `node.kids` is what scripts see, `flat.kids_of(node)` what is shown.
- A closure of OMG that holds numbers of heap objects is invisible to the engine's collector:
  `c.add_roots`, or a class with a line in `host_trace`.
- A new CSS property needs a line in `grammar.omg`, or it is refused.
- `css.zoomed()`: layout and paint count in pixels of the screen, scripts in those of the page.
- The window layer (`tools/ui/xwindow.omg`) says `closing` when somebody wants to close, and
  `close` when it is gone. Handle both.
- A forgotten page in a request means "the user asked for it", who may do everything. Everything that
  fetches for a page has to name it ([17](../adr/0017-pages-kept-apart.md)).
- The list of public suffixes ages: `omg tools/browser/mksuffixes.omg` before a release.
- Do not run `omg --fmt` over the old files (`dom`, `browser`, `css`, `paint`, `layout`, `html`): it rewrites all of them.

## What comes next

1. Writing on pages (`writing.omg`, [T40](../../BACKLOG.md)) works for keys, the mouse, commands and input methods. Missing: copying and
pasting with the look of the text (`pasted()` takes `[text, html]` already, but nobody fills in the second, and `harmless()`, which takes scripts out
of it, has not been reviewed for that), `designMode`, `plaintext-only` for Ctrl+B and Enter, a line under text that is still being
chosen, speed when a thousand pieces get a new look at once. 2. A review of `guard.omg`,
`site.omg`, `net.omg`, `tls.omg`, `cookies.omg` by somebody who did not write them. 3. `Intl` with time zones. 4. Several
requests at once: a page with 50 pictures waits for each. 5. Rights for a page on Windows: a token without any
and a job object, which `process_start` cannot give yet. 6. Text in SVG, text in columns, animations.
