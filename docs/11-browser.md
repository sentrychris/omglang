# 11. A web browser

`tools/browser/browser.omg` is a web browser:

```sh
omg --build tools/browser/browser.omg browser
./browser https://en.wikipedia.org/wiki/Web_browser
```

It fetches a page over HTTP or HTTPS, reads its HTML and CSS, lays it
out, draws it with the fonts of the system, shows its pictures, and
lets you follow links, go back and forward, scroll, and fill in and
send forms. It runs the scripts of pages, in a JavaScript engine of
its own.

Everything between the socket and the pixels is OMG: the HTTP client,
TLS and the ciphers and certificate checks under it, the HTML and CSS
parsers, layout, the reading of TrueType fonts and the drawing of
their letters, the PNG, JPEG, GIF and WebP decoders, the drawing of SVG,
and the JavaScript engine with the document it shows to scripts. No library is linked in
and no program of others is started. `browser` is one executable of about
33 MB, and `--target windows-x64` gives the same thing for Windows
from Linux. The source is some 119,000 lines in 143 files, 25,000 of
them the JavaScript engine.

- [Using it](#using-it)
- [A page is locked in](#a-page-is-locked-in)
- [The parts](#the-parts)
- [Fetching](#fetching)
- [What a page may do outside of itself](#what-a-page-may-do-outside-of-itself)
- [HTTPS](#https)
- [HTML](#html)
- [CSS](#css)
- [Layout](#layout)
- [Letters](#letters)
- [Pictures](#pictures)
- [Drawing](#drawing)
- [JavaScript](#javascript)
- [How fast it is](#how-fast-it-is)
- [How it is tested](#how-it-is-tested)
- [What is not there](#what-is-not-there)

## Using it

```sh
./browser                        # a start page
./browser example.com            # taken as https://example.com
./browser page.html              # a file; a directory is listed
echo example.com/x | ./browser - # the address from the standard input, where others cannot read it
./browser --screenshot out.png --size 1280x900 https://example.com
```

| Option | What it does |
| ------ | ------------ |
| `--size WxH` | The size of the window. 1100x760 when not given. |
| `--screenshot FILE` | Load the page, save a picture of the window as a PNG, and leave. No window is opened, so this works with no screen. |
| `--scroll N` | With `--screenshot`: the page scrolled down `N` pixels. |
| `--page-only` | With `--screenshot`: the page alone, without the bar and the scroll bar. |
| `--proxy HOST:PORT` | Go through an HTTP proxy (`CONNECT` for HTTPS). |
| `--ca-file FILE` | Trust the certificates in this PEM file as well as the built-in ones. |
| `--no-js` | Do not run the scripts of pages. `<noscript>` content is shown then. |
| `--console` | Print what scripts write with `console.log` and its relatives on the terminal, and the errors nothing caught. |
| `--dump` | Load the page, print it as HTML the way its scripts left it, and leave. Alone or with `--screenshot`. |
| `--wait MS` | With `--screenshot` or `--dump`: how long timers and requests of scripts may go on before the picture is taken, 3000 when not given. The browser leaves sooner when nothing is waiting. |
| `--script-limit MS` | With `--screenshot` or `--dump`: how long one script may take, 60000 when not given. After that no script of the page runs any more. |
| `--private` | Keep nothing of this run, and use nothing of earlier ones. "Private" stands beside the address then. |
| `--profile DIR` | Remember things in this folder instead of the [usual one](#what-it-remembers). With `--screenshot` and `--dump` nothing is remembered without this. |
| `--downloads DIR` | Save files in this folder instead of the [usual one](#files-from-the-web). With `--screenshot` and `--dump` no file is saved without this. |
| `--verbose` | Say on the terminal how long each step took. |
| `--zoom N` | Pages N times as large. |
| `--keys "Tab Shift+Tab x"` | For testing, with `--screenshot` or `--dump`: press these keys when the page is there, by the names that scripts have for them. |
| `--collect-always` | For testing: free the objects scripts no longer reach at every chance, not when enough have gathered. |

| Key | What it does |
| --- | ------------ |
| Ctrl+L | Put the cursor in the address bar. Enter goes there. Bookmarks and pages you have been to that fit what you type are listed below it; Down and Up choose one, and so does a click. |
| Tab, Shift+Tab | To the next link, button or field, and back. It gets a ring and is scrolled into sight; behind the last one comes the address bar. A page that says which field is to begin with (`autofocus`, or `focus()` in a script) is heard. |
| Enter, Space | Follow the link, press the button, tick the box, open the list. Arrows go through a list or a group of radio buttons, a letter to the next choice that begins with it. |
| Ctrl+F | Find text on the page. Enter goes to the next place, Shift+Enter to the one before; after Escape, Tab goes on from what was found. |
| Ctrl+. | In a field: emoji and other signs, [by what they are called](../tools/typing/README.md#using-them). |
| Ctrl++, Ctrl+-, Ctrl+0 | Pages larger, smaller, as they were. Ctrl and the wheel do it too. |
| Ctrl+N, Ctrl+Shift+N | [Another window](#windows), or a private one. |
| Ctrl+D | Make a bookmark for the page, or remove it. The star beside the address does the same. |
| Ctrl+B | The [bookmarks](#bookmarks). |
| Ctrl+H | The history: where you have been. |
| Ctrl+J | The [files](#files-from-the-web) that you have saved. |
| Ctrl+S | Save the page as a file. |
| Alt+Left, Backspace | Back. |
| Alt+Right | Forward. |
| F5, Ctrl+R | Load the page again. |
| Escape | Stop (also a [script that does not end](#scripts-that-do-not-end)), or leave the field being typed in. |
| Arrows, Space, PageUp, PageDown, Home, End | Scroll the page, or the [box that scrolls](#layout) around what was clicked last. The mouse wheel does that with what is below the pointer, with Shift from side to side, as two fingers on a touchpad do, and the scroll bars do too. |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | [Select](#selecting-and-copying) everything, copy, cut, paste: on the page, in a field, in the address bar. |
| Ctrl+Shift+H | The headings of the page in a list. Enter goes to one. |
| F7 | A caret in the page, or none again. With it the arrows go through the text. |
| Ctrl+Q | Leave. |

The window has the colours and the size of the desktop's theme, also
while it changes (elsewhere `OMG_THEME` and `OMG_SCALE` say which). With
a dark theme a page is asked for its dark side, if it has one
(`prefers-color-scheme`). With one of high contrast a page has to do with
the colours of the theme: one ground, one colour for text and one for
links, lines around everything that had some or that only its ground made
a button, and a plain ground under text that stands on a picture
(`forced-colors: active` and `prefers-contrast: more` are true then).

A click on a link follows it, and the status line at the bottom shows
where a link leads while the pointer is over it. With the middle button, or
with Ctrl or Shift held, the link opens in another window. Text fields, password
fields, text areas, check boxes, radio buttons, drop-down lists and
buttons work, and a form is sent as it asks: with GET or POST, also with
files. A field for files opens the same dialog as every other program; where the
page takes several, choose them with Ctrl or Shift held. The page hears the
names and what is in the files that you choose, and nothing else.

A form is not sent while something in it is wrong: a field is empty that must
not be, an address has no `@`, a number is too large. A box beside the first
such field says what, until the next key or click.

When something goes wrong (no such host, a certificate that cannot be
trusted, a page that never answers) the browser shows a page saying
what happened, in words, and stays usable.

## Selecting and copying

Pull the mouse over the text with the button held, and Ctrl+C copies what
is selected. Two clicks take a word, three a paragraph, and pulling on
after them goes by words or paragraphs. With Shift a click or the arrow
keys move the end of the selection, with Ctrl too by whole words. When the
mouse leaves the window above or below, the page rolls on.

What is copied is text, with new lines where the page shows them, an empty
line after a paragraph and a tab between the cells of a table. A page can
say that something is not to be selected (`user-select: none`: numbers of
lines, the text of a button), and it is left out.

F7 puts a caret into the page, for selecting without a mouse:

| Key | With the caret |
| --- | -------------- |
| Arrows, Home, End, PageUp, PageDown | Through the text; with Ctrl by words, or to the beginning and the end of the page. |
| The same with Shift | Select. |
| Enter | Follow the link in which the caret stands. |
| H, Shift+H | To the next heading, and the one before. |
| 1 to 6 | To the next heading of this level. |
| F7 | No caret any more. |

In a field the same keys and clicks work, and Ctrl+Z and Ctrl+Y take back
what was done and do it again. A password can be selected and written
over, but not copied.

For who hears the page with the [screen
reader](../tools/desktop/reader/README.md), going to a heading of the list
puts the caret there, and the arrows read on line by line.

## Windows

There are no tabs: each page that is to stay open has a window of its own.
Each window is a program of its own too, and the page in it [another
one](#a-page-is-locked-in), so a page that is busy holds up neither the other windows nor the
address bar of its own. They share the logins and everything else under
[What it remembers](#what-it-remembers).

A link or a form that asks for a new window (`target="_blank"` or any name)
gets one. A script (`window.open`) gets one only just after you have
clicked or pressed a key on the page, one for each time, and cannot reach
into it: `window.open` returns `null`. Sites whose login is a small window
that reports back to the page behind it do not work for that reason. What
a page's `Content-Security-Policy` says about forms cannot be checked in
another window, so such a form stays in this one. What a site has shut in
(`sandbox`) stays so in the windows that it opens, unless the site says
otherwise.

Windows that a private window opens are private as well. They start with
its cookies, and from then on each has its own.

## Names and passwords that a server asks for

Some servers want to know who you are before they show any page: routers,
cameras, places where programs are tried out ("HTTP authentication", the
ways Basic and Digest). A small window with two fields hangs from the bar
then, and what was on show before is gone, so that nothing of another page
stands around it. It says which server asks, all of its name, and whether
others on the way could read what you type. What the server would like to
have written there is left out: it could pass for something else.

The bar can be used meanwhile, and whoever goes somewhere else there does
not have to answer. After *Cancel* or Escape there is the page that the
server has for strangers. The browser asks for pages that you go to,
never for what a page wants to have: a picture or a script gets what is
known, or nothing.

Name and password are kept until the window closes, or until you have the
browser forget everything, and never on the disk. A window that a page
opens knows them from the start, a private one that you open does not.

## Files from the web

What the browser cannot show, and what a server says is to be saved
(`Content-Disposition: attachment`, or a link with `download`), goes to the
disk while the page stays as it is. A strip at the bottom shows how far it
is, and lets you stop it, open the file, or show its folder. Ctrl+J lists
all of them, with where they came from.

- They go to the folder that your desktop names for this
  (`XDG_DOWNLOAD_DIR` in `user-dirs.dirs`), else to `Downloads` in your
  home folder.
- The server says what the file is called. The browser takes only the last
  part of it, and changes what is dangerous: names of devices on Windows,
  a dot or `-` in front, characters that nobody sees or that turn the
  direction of writing (so that a program looks like a picture), and names
  that are too long. Shortcuts and the like, on which a system acts as soon
  as they lie in a folder (`.lnk`, `.url`, `.desktop`), get `.download` at
  the end. Programs keep their names. Nothing is written over: there is
  `x (2).txt` then.
- Until all of it is there the name ends in `.part`. One that ends too
  early, is refused by the disk, or hears nothing for a minute is removed,
  and the strip says why. It is not resumed.
- A page can save one file without being asked, and one more each time that
  you click or press a key on it.
- A page that came over HTTPS cannot save a file that did not.
- On Windows the file is marked as one that came from the web.
- With files under way the window asks before it closes. On Windows it
  cannot: it goes, and the browser ends when the files are there.

## Bookmarks

The star beside the address, or Ctrl+D, makes one. They are on the page
that a new window begins with, on their own page (Ctrl+B), and first among
what the address field offers. "Forget everything" leaves them alone.

On their page they can be saved as the kind of file that all browsers read
and write (`bookmarks.html`), and those of another browser be taken over
from such a file, up to 5,000. Folders are not kept, and links that are
scripts are left out.

## What it remembers

When it is started again, the browser still has

- the cookies that say for how long they are meant, so whoever was
  logged in still is. Those that do not say it end when the last window
  closes (or when the next one opens, should the last one have crashed);
- which servers have said that they are only to be asked over HTTPS
  (`Strict-Transport-Security`). Nobody on the way can then answer in
  their place, in a café for example;
- what sites have put into `localStorage`, up to 5 MiB for each origin
  about 50 MiB for all names of one owner, and 500 MiB in all. What
  nobody has come back to for 400 days goes, and where there is too much
  what was not used for longest;
- where you have been in the last 90 days, 5,000 pages at most, and 1,000
  of one owner. Of the addresses that a page goes to by itself only the
  last is there. Ctrl+H shows it. A single page can be forgotten there, and so can everything.
  That covers all of this list, in other running browsers too, and
  nothing of it is left in the files. A single page is out of the files
  some minutes later, or with the next start. A drive may keep blocks
  that no file has any more; only an encrypted disk helps against that.

All of it is in one folder: `$XDG_DATA_HOME/omg/browser`, which is
`~/.local/share/omg/browser` when that is not set, and
`%LOCALAPPDATA%\omg\browser` on Windows. Only its owner can look into it.
What is in the files is not encrypted: a program that runs as the same
user can read them, and with the cookies be logged in as you are.

Several browsers can run at the same time and share it. A login in one is
one in the others a second later, and so is what a site stores in
`localStorage`. A crash of the browser
costs what was new in the last second (more where a page stores
megabytes again and again: they are written at 100 KB a second), and a power cut what the system had
not yet written to the disk, on Linux up to half a minute. What was there
before is not harmed by either.
How that works is at the top of `tools/lib/keep.omg`.

`--private` and Ctrl+Shift+N start a browser that has none of it and leaves
nothing but the files that you save.
Pages from the web cannot open the browser's own pages, so none of them
can have you forget everything.

## A page is locked in

What a page brings along is written by strangers: its scripts, but also pictures and fonts
that are made to trip whoever reads them. So the page on show runs in a
process of its own, which **gives up all rights before it has seen the first byte of it**
([ADR 49](adr/0049-pages-without-rights.md)). It cannot open a file, connect to
anybody, start a program or see the screen. It has the document, draws it, and
talks to the other half of the browser, which holds the cookies, the network and the window:

```
        the browser                                       a page
 window, keys, address bar          ── clicks, keys ──>   HTML, CSS, scripts
 cookies, storage, history          <── wants this ───    layout, letters, pictures
 which request may go where         ── bytes ────────>
 files, clipboard, dialogs          <── its picture ──    no files, no network, no window
```

The browser does not believe what it hears. It knows which page it has started and whether
the user has clicked, and what the page says of either counts for nothing. A page that
says something senseless is ended. The next page has a new process, also when it is of the same site.

| | |
| - | - |
| Linux, OMG OS | The kernel refuses everything (seccomp). |
| macOS | A set of rules of the system ("pure-computation") does. |
| Windows | **Not locked in.** The page has a process of its own there too, but with all rights of the user. |

`browser --verbose --dump about:home` says which it is: "the page is locked in", or why not.

What this does not do: a page that has taken over its own process still has what is in this page: what
you type into it, and what its site lets it ask for. With the readers of certificates and of HTTP it is the same. Each connection has
[a process without rights](#many-requests-at-once) as well, and whoever takes that over has
what goes over this connection, cookies for this server among it, and nothing else. On Windows they are still
beside all cookies.

## Pages inside of a page

`<iframe>` shows another page inside of a page: a login, a payment, a film, a map. Each is **a page of its own,
with a process of its own** ([ADR 53](adr/0053-a-page-in-a-frame-is-a-page-of-its-own.md)), locked in like the one around it.
Neither can read the other. The shop does not learn what is typed into the bank's form, even if somebody has taken over its page.

- **The picture** is put together by the browser from those of the pages. What lies above a frame (a menu, a shadow, a round
  corner) lies above it here too, half see-through or not. `transform` moves, enlarges and shrinks frames.
- **The mouse and the keys** go to the page under the mouse and to the one that was clicked last.
  Tab goes into a frame and out of it again, and what is typed goes to one page only. Scrolling goes on in the page around when
  a frame has come to its end.
- **Scripts** of two pages talk with `postMessage()` and `MessageChannel`. The browser says from whom a message comes, and delivers
  it only to the origin that it is for. Apart from that a script can count the frames of another page, ask whether it is closed, and send
  it to another address, where the standard allows that.
- **Cookies and storage**: in the page of another site a frame gets only cookies with `SameSite=None; Secure`, and what it keeps
  is kept for this pair of sites. A site that is in many pages cannot follow somebody through them with its storage. With its cookies it can,
  as in Chromium.
- **What a page may refuse**: to be shown inside of another (`X-Frame-Options`, `frame-ancestors`), or to have certain pages inside of it
  (`frame-src`). The browser says so in the place of the page.
- **`sandbox`** takes away what it names, for the page and for all inside of it: scripts, forms, windows, downloads, its own origin.
  A page of another site inside of a frame opens a window, leads the whole window elsewhere or saves a file only after
  the user has clicked in it.
- `srcdoc`, `loading="lazy"`, `name` and `target`, `referrerpolicy` and `<frameset>` work.

A frame costs about 5 ms and 6 MB. A window has 60 at most, and eight inside of one another.

A page can put a frame where its reader does not expect it, or lay something over it, and so have them click on something they
do not see. That is so on the web, and a site that minds has to refuse to be shown in others.

## The parts

Each is a file in `tools/browser/` that can be imported and used alone;
the comment at the top of each says how. What draws is shared with other
programs and lives in [`tools/draw/`](../tools/draw/README.md).

| File | Lines | What it is |
| ---- | ----- | ---------- |
| `browser.omg` | 3,670 | The browser: the window with its bar, history, the network, files, dialogs; which page is on show. |
| `family.omg` | 450 | The pages inside of a page: who is in whom, how large, and one picture of them all. |
| `hands.omg` | 270 | Which of them the mouse and the keys are for. |
| `wires.omg` | 80 | Where the ends of a `MessageChannel` are that goes from one page to another. |
| `page.omg` | 6,780 | The process of a page: loading what belongs to it, scrolling, the mouse and keys, forms, finding text; what scripts ask of the window. |
| `pages.omg`, `link.omg`, `door.omg` | 490 | Starting and ending these processes; what the two say to each other, and how it goes over. |
| `guard.omg` | 390 | What a page may say and what it gets: every question of it is answered here. |
| `pane.omg`, `confine.omg` | 290 | The page's end of the line, its picture; giving up the rights. |
| `coming.omg`, `ahead.omg` | 410 | What a page has asked for and what is not here yet; looking through a page for what it will ask for. |
| `own.omg` | 40 | The pages of the browser itself, and when something goes wrong. |
| `reach.omg` | 320 | A page without a mouse: the order of Tab, and where a text stands. |
| `chosen.omg` | 1,030 | The text of a page as one can select it: which letter is under the mouse, where the words and lines are, what is copied. |
| `ranges.omg` | 970 | The same for scripts: `Selection` and `Range`. |
| `typed.omg` | 270 | What a key does in a field. |
| `aloud.omg` | 440 | A page in words, for the [screen reader](../tools/desktop/reader/README.md): what each thing is called and what it is; the list of headings. |
| `compose.omg` | 95 | Chinese, Japanese and Korean from the keyboard, and emoji by their names, by the [input methods](../tools/typing/README.md) of the desktop. |
| `url.omg` | 660 | Addresses: taking them apart, resolving a relative one, changing a part, percent escapes. |
| `hosts.omg` | 570 | The names and numbers of servers, each written in one way: letters of all alphabets, IPv4, IPv6. |
| `letters.omg`, `letter_tables.omg` | 340 | What is known about the letters of all alphabets: normal forms, marks, which way they run; the tables, from Unicode 17 (generated by `mkletters.omg`). |
| `classes.omg`, `class_tables.omg` | 580 | Which kind of character something is (`\p{...}`), capital and small letters; the tables, from Unicode 17 (generated by `mkletters.omg`). |
| `breaks.omg`, `break_tables.omg` | 430 | Where a line may end (UAX #14 of Unicode, and what `line-break` and `word-break` change in it); the tables, from Unicode 17 (generated by `mkletters.omg`). |
| `tongues.omg` | 380 | Capital and small letters of single languages, names of languages, `text-transform`. |
| `mimes.omg` | 200 | Types such as `text/html; charset=utf-8`; `data:` addresses. |
| `net.omg`, `io.omg` | 1,550 | Fetching what an address names: which request goes next and on which connection, redirects, cookies, permissions; `file:` addresses. |
| `h1.omg`, `h2.omg`, `hpack.omg` | 1,210 | HTTP/1.1 and HTTP/2 on one connection; how HTTP/2 writes headers. |
| `carry.omg`, `carriers.omg` | 840 | One connection from its beginning to its end; the processes that carry them. |
| `site.omg` | 410 | What a page may do outside of itself, and what it says about where it is. |
| `csp.omg` | 440 | The rules that a page brings itself, and checksums. |
| `cookies.omg` | 480 | Cookies: which are taken, and which go to whom. |
| `logins.omg` | 260 | Names and passwords that a server asks for itself (Basic, Digest). `md5.omg` is for old ones of these servers, and for nothing else. |
| `https.omg` | 180 | Which servers are only asked over HTTPS. |
| `profile.omg`, `../lib/keep.omg` | 1,540 | What is still known in the next run; the files for that. |
| `windows.omg` | 80 | Opening another window, which is another program. |
| `saving.omg` | 610 | Files that go to the disk: which, under what name, and writing them. |
| `names.omg`, `suffixes.omg` | 1,820 | Who owns the name of a server; the list for that (generated by `mksuffixes.omg`). |
| `tls.omg` | 1,010 | TLS 1.3 and 1.2, the client's side. |
| `sha.omg` | 400 | SHA-256, SHA-384, SHA-512, HMAC, HKDF; SHA-1 for names and for scripts. |
| `aead.omg` | 720 | ChaCha20-Poly1305 and AES-GCM. |
| `pk.omg` | 800 | Big numbers; X25519, P-256, P-384 and P-521; ECDSA and RSA signature checks. |
| `ciphers.omg` | 400 | What only scripts ask for: AES-CBC, AES-CTR, AES-KW, AES-GCM with nonces and tags of any length, PBKDF2. |
| `pairs.omg` | 730 | The secret halves of the keys of scripts: signing with ECDSA and RSA, agreeing on a secret, RSA-OAEP, new pairs of keys, keys as DER. |
| `x509.omg` | 1,220 | Certificates: reading them and deciding whether a chain can be trusted. |
| `revoked.omg` | 680 | Whether an authority has taken a certificate back: stapled answers (OCSP) and lists (CRLs). |
| `roots.omg` | 250 | The certificate authorities trusted to begin with (generated by `mkroots.omg`). |
| `../lib/inflate.omg` | 560 | Unpacking gzip and zlib. |
| `html.omg`, `entities.omg` | 640 | The calls for documents, from a tree back to text, named characters. |
| `charsets.omg`, `charset_tables.omg` | 1,330 | The encodings from before UTF-8: which one something is in, reading, writing; the tables (generated by `tests/browser/mkcharsets.js`). |
| `tree.omg` | 2,740 | The parser: from the text of a page to a tree of elements. |
| `css.omg` | 7,480 | Style sheets: parsing, matching, the cascade, computing values. |
| `tokens.omg` | 450 | A text of CSS cut into its pieces exactly as the standard says, and written again. |
| `grammar.omg`, `amounts.omg`, `maths.omg`, `hues.omg`, `fills.omg` | 2,670 | Which values each property may have, and how they are written: words, lengths, sums, colours, pictures and gradients. |
| `shorts.omg`, `blocks.omg` | 1,450 | Short properties (`margin`, `font`, `grid`) taken apart and put together; the declarations in a pair of braces. |
| `selectors.omg` | 440 | Selectors as texts: is one right, how is it written. |
| `rules.omg` | 500 | A style sheet as a list of rules, and their texts. |
| `styles.omg`, `sheets.omg` | 1,020 | What scripts can do with these: `element.style`, `document.styleSheets`, rules, `new CSSStyleSheet()`. |
| `queries.omg` | 400 | Media queries: reading them, whether they hold, how they are written. |
| `sums.omg` | 610 | `calc()` and the other functions that count, and the units. |
| `computed.omg` | 630 | What scripts are told about the style of an element. |
| `moves.omg` | 290 | What `transform` and its relatives do to a box. |
| `motion.omg` | 1,430 | What moves: transitions and animations of style sheets and of scripts, what each element has at a time, which events that makes. |
| `tempo.omg` | 410 | Their time: easing, delays, turns, and how far one is. |
| `tweens.omg`, `swings.omg`, `poses.omg` | 1,130 | What lies between two values: numbers, lengths, colours, shadows, filters, shapes; lists of `transform`; matrices taken apart. |
| `syntax.omg` | 120 | The same for the custom properties that `@property` describes. |
| `players.omg` | 1,120 | Animations for scripts: `element.animate()`, `Animation`, `KeyframeEffect`, `document.timeline`. |
| `layout.omg` | 5,560 | Where everything goes: blocks, lines, floats, what is placed by position; from the left or from the right. |
| `flex.omg`, `grid.omg`, `tables.omg` | 3,190 | Flex boxes, grids and tables. |
| `align.omg`, `tracks.omg` | 620 | How room is shared out; columns, rows and lines of a grid. |
| `rolls.omg` | 510 | Boxes that scroll: how much there is in them, how far each is moved, what sticks. |
| `controls.omg` | 360 | How buttons, fields, menus, sliders and bars look, and how large they are. |
| `menus.omg` | 200 | Which lines a menu has, and which of them are chosen. |
| `counters.omg` | 920 | Numbers of lists and other counters, how they are written, quotation marks. |
| `clips.omg` | 400 | Outlines that boxes are cut along. |
| `webfonts.omg`, `descriptors.omg` | 790 | The fonts that a page brings along: what `@font-face` says of them, and which of them, or of the system's, has each letter of a text. |
| `fontset.omg` | 510 | The same fonts for scripts: `FontFace`, `document.fonts`. |
| `../draw/font.omg` and five more | 5,130 | TrueType files: finding them, reading them, turning outlines into pixels; letters that join, and the order of mixed text. |
| `../draw/image.omg`, `jpeg.omg`, `webp.omg`, `vp8.omg` | 4,530 | PNG, JPEG, GIF and WebP decoders. |
| `paint.omg`, `../draw/canvas.omg` | 4,960 | From boxes to a list of things to draw, and drawing them. |
| `sources.omg` | 190 | Which of several files an `<img>` shows: `srcset`, `sizes`, `<picture>`. |
| `backdrop.omg` | 320 | What is behind the text of a box: its layers of pictures and gradients, its shadows. |
| `../draw/gradients.omg`, `shadows.omg`, `filters.omg` | 780 | Colours that run into one another, shadows of boxes, blurring and changing the colours of what is drawn. |
| `dom.omg` | 10,270 | The page as scripts know it: `document`, elements, events, timers, requests. |
| `faces.omg` | 390 | Which interface each element has, which properties stand on it, and those that are an attribute under another name. |
| `lists.omg` | 140 | Lists of nodes, most of which follow what happens to the page. |
| `customs.omg` | 780 | Elements that scripts define (`customElements`): the registry, making them, what they are told and when. |
| `internals.omg` | 270 | What only the class of such an element sees (`attachInternals`): its value and faults as a field of a form, its states for style sheets. |
| `flat.omg` | 200 | The tree as it is shown: shadow trees in the place of children, and what each `<slot>` shows. |
| `shadows.omg` | 270 | Shadow trees for scripts: `attachShadow()`, `ShadowRoot`, slots and the event `slotchange`. |
| `tokenlist.omg` | 200 | `classList`, `relList` and the like: the words of an attribute as a list. |
| `children.omg` | 540 | What scripts do to children and texts (`appendChild` to `replaceChildren`, `splitText`), and why it cannot be done. |
| `images.omg` | 310 | What scripts see of an `<img>`: `complete`, `currentSrc`, `decode()`, the events `load` and `error`. |
| `inner.omg` | 560 | `innerText`: the text of an element as a page shows it. |
| `attrs.omg` | 560 | Attributes for scripts: reading and changing them, those with a namespace, attribute nodes. |
| `watch.omg` | 330 | `MutationObserver`: who hears of which change. |
| `walk.omg` | 370 | `TreeWalker` and `NodeIterator`. |
| `frames.omg` | 630 | What happens once for each picture that is drawn: `requestAnimationFrame()`, `ResizeObserver`, `IntersectionObserver`. |
| `posts.omg` | 760 | Values that a page sends, and copies of them: `structuredClone()`, `MessageChannel`, `BroadcastChannel`, `postMessage()`; the same as bytes for another page. |
| `framed.omg` | 300 | `<iframe>` and `<frame>` in the page around them: what they load, how large they are, when they are told `load`. |
| `others.omg` | 180 | The window of another page as a script sees it: `parent`, `top`, `frames[0]`, `contentWindow`. |
| `happen.omg` | 600 | The kinds of events, what each of them carries, and how a script makes one. |
| `subtle.omg` | 990 | `crypto.subtle`: the keys of scripts and what they may be used for. |
| `around.omg` | 690 | What a window has around its document: `navigator`, `screen`, `performance`, `matchMedia()` and more. |
| `rects.omg` | 110 | `DOMRect`: where something is, as scripts are told. |
| `sketch.omg` | 1,310 | `<canvas>` for scripts: the 2D context, gradients, patterns, `Path2D`, `ImageData`, `ImageBitmap`, `OffscreenCanvas`. |
| `matrix.omg` | 450 | `DOMMatrix` and `DOMPoint`. |
| `../draw/board.omg`, `sheet.omg` | 1,670 | What a canvas is drawn with: a matrix, a clip and a path on a picture that can be seen through, and the 26 ways to put colours together. |
| `rows.omg` | 250 | Tables for scripts: rows, cells, `insertRow()` and the like. |
| `checks.omg` | 650 | What is wrong with a field: `required`, `pattern`, `min`, dates, addresses. |
| `forms.omg` | 510 | What a form sends: which fields count, their values, and how all of it is written for the server. |
| `states.omg` | 160 | Which elements the mouse is over, which has the keyboard, which fields are right: what `:hover` and the like ask. |
| `mouse.omg` | 270 | What scripts hear of the mouse: pointer events and mouse events, clicks in a row, who has caught it. |
| `panel.omg` | 150 | Dialogs of the [toolkit](../tools/ui/README.md) that lie over the page, for the browser's own questions. |
| `picker.omg` | 70 | The one in which the user chooses files. |
| `asking.omg` | 40 | The one in which they type a name and a password. |
| `blobs.omg` | 330 | `Blob`, `File` and `FileReader` for scripts. |
| `streams.omg` | 2,780 | `ReadableStream`, `WritableStream`, `TransformStream` and what changes text and bytes on their way through them. |
| `params.omg` | 560 | `Headers`, `FormData` and `URLSearchParams`: values under names. |
| `addresses.omg` | 210 | `URL` for scripts, and the parts of an address as links and `location` tell them. |
| `fetches.omg` | 760 | `fetch()`, `Request`, `Response` and their bodies. |
| `xhr.omg` | 570 | `XMLHttpRequest`. |
| `eventsource.omg` | 230 | `EventSource`: a server that says something from time to time. |
| `loader.omg` | 460 | Modules: fetching them, and the names a page gives them. |
| `js/` | 26,800 | The JavaScript engine, twenty-one files. See [JavaScript](#javascript). |
| `util.omg`, `../lib/utf8.omg` | 440 | Helpers for strings and bytes. |

A page goes through them in this order, the first two steps and the last in the browser, all others in the page's process:

```
address ── url ──> net (tls) ──> bytes ── html ──> tree of elements
                                                         │  css: every element gets its style
                                                         ▼
window <── canvas <── display list <── paint <── boxes <── layout
```

The scripts of the page run while the tree is made, each when the parser
has come to its end tag, before the first layout, and may change it; after
that they run when something happens (a click, a timer, an answer from the
network).

The tree of elements is kept, so a change of the window's width, a
click on a check box or a script that changes the page starts again
from the styles, not from the network.

## Fetching

`net.fetch(address, net.ask("page", ""))` returns a dict: `status`,
`headers` (names in lower case), `body` (a byte list), `url` (the
address after redirects) and, when `status` is 0, `error` saying why
nothing came back. `net.ask(kind, page)` says what the thing is for and
which page wants it, `""` when the user does; the method, a body and
more headers are put into what it returns. That waits; what must go on
meanwhile uses `net.begin()`, which gives a transfer back, and calls
`net.step()` as often as it can.

- HTTP/2 with servers that offer it, HTTP/1.1 with all others. See
  [Many requests at once](#many-requests-at-once).
- Bodies with a `Content-Length`, in chunks, or ended by the server
  closing; gzip, deflate and Brotli unpacked. Servers are told of Brotli only
  over HTTPS and on this computer, as in other browsers.
- Redirects followed, up to twenty in a row, with the method changed
  to GET where the status says so.
- Cookies as RFC 6265bis has them: `Domain`, `Path`, `Secure`,
  `HttpOnly`, `SameSite`, `Max-Age`, `Expires`, and the names that begin
  with `__Secure-` and `__Host-`. At most 180 for each owner of a name
  and 3,000 in all, none for longer than 400 days.
- Logins that a server asks for (`401`, Basic and Digest with MD5 or
  SHA-256), see `logins.omg`. They go along without being asked for in
  the folder where they were wanted and below it. For a page of another
  site only a link leads there with them, as with cookies: neither its
  forms nor its pictures. The password for a proxy (`407`) is missing.
- Through a proxy when asked: plain requests are handed to it, HTTPS
  goes through a `CONNECT` tunnel.
- IPv4 and IPv6. When a name has several addresses they are tried one after
  the other, first with little patience and then with more, and the one
  that answered is tried first the next time.
- `file:` reads from the disk and turns a directory into a page listing
  it; `data:` decodes the address itself.

### Many requests at once

A page asks for everything it can as early as it can. When its text is here
`ahead.omg` looks through it once and asks for the scripts, style sheets and
pictures it names, while the parser may still wait for the first script. What is
asked for early gives the page nothing that it could not have had later: its
rules are looked at when the request goes out and again when the parser gets there,
and a page hears of what was refused only if it did need it. What nobody
has needed when the page is there is thrown away, but for what a
`<link rel="preload">` names. For a `<link rel="preconnect">` a connection is made ahead of time.

`net.omg` decides what goes next. Style sheets and scripts that hold up the
page go before what scripts ask for, then pictures that can be seen, then the others.
Pictures with `loading="lazy"` are not asked for before the window comes near.

| | |
| - | - |
| HTTP/1.1 | Six connections to a server at most, one request at a time on each. |
| HTTP/2 | One connection, with up to 100 requests at once. When the server wants fewer than 20 at once it gets more connections, six at most. |
| All together | 28 connections, and four more for lists of revoked certificates. |
| A page | 1,000 requests that the browser knows of, or 3,000 when they are not for pictures. The others wait in the page. |

Whether a server speaks HTTP/2 is only known when the first connection is
there, so the others wait for that, 300 ms at most. A connection is kept for
a minute after its last request. Requests that say who the user is (with cookies) and those that do not never
share one, nor do those of pages from different sites: a server can see that
all of one connection comes from one person.

A server that never answers must not take the place of others. When few connections are left it gets one instead
of six until it is there, and the same after three seconds in any case. Connections on the way for a page that is
gone make room for the next one.

A request goes out once more on another connection when the one it was sent on had been used before and
ended without a word, as servers close those that nobody uses. Its method makes no
difference there, as in Chromium. When the server says that it has not looked at a request (`GOAWAY`, `REFUSED_STREAM`),
it goes out up to three times more.

Each connection has a process of its own (`carriers.omg`), which gives up its
[rights](#a-page-is-locked-in) once it is connected. So the window does not stand still while a
certificate is checked, and what a server sends is taken apart by somebody who
holds no cookies and no files. They are started from a copy of the browser that was made before it
read anything of the user's ([ADR 63](adr/0063-connections-have-processes.md)).
On Windows, where a program cannot be copied, and in programs without a window (`fetch` of
OMG OS, the package manager), connections are in the program itself: all goes on at
once there too, but for connecting, which waits.

A server that means harm has these limits. Its headers may have 256 KB (HTTP/2) or 1 MB. It can send no
more than 16 MB on one connection, and 2 MB of one answer, before somebody has taken them,
as HTTP/2 lets the receiver say how much it has room for. Its table for writing headers has
4 KB. 10,000 frames in a row that are of no use end the connection, and so does anything
that the standard forbids.

## What a page may do outside of itself

A page comes from somebody the user need not trust, and is shown by the same
browser as the page of the bank. That it is [locked in](#a-page-is-locked-in) keeps it from the
user's files; what it may ask the web for is another matter. `site.omg` has the rules that keep them
apart. They are those of the standards that browsers share, and are
looked at again for every redirect.

| | |
| - | - |
| Reading | A script reads what its own origin has (the same scheme, host and port). Another origin has to say in its answer that it may (`Access-Control-Allow-Origin`, "CORS"), and once more when the user's cookies go along. |
| Asking | What a form or a link could not send, such as `PUT`, JSON or a header of its own, is sent to another origin only after that has agreed to it in answer to an `OPTIONS` request. The answer is kept as long as it says, two hours at most. |
| Files | A page from the web has no way to `file:` addresses: not as a link, a picture, a script or a redirect. Scripts never read files, not even those of a page that is a file itself. Such a page has pictures, style sheets, scripts and fonts beside it, by what they are called, and anything that another browser has saved with it (`NAME_files`). |
| Headers | A script cannot set those that servers rely on: `Origin`, `Referer`, `Cookie`, `Host` and the others that the Fetch standard names. `Sec-Fetch-Site`, `-Mode` and `-Dest` tell the server who asks. |
| The address bar | `history.pushState` and `replaceState` can change the path, the query and the fragment, never the origin. |
| Where one comes from | Another origin hears only the origin of the page, and a server without HTTPS nothing about a page that had it. A page can ask for less or more with `Referrer-Policy`, `<meta name="referrer">`, `referrerpolicy` and `rel="noreferrer"`. |
| Cookies | Those of another site go along only if they say `SameSite=None; Secure`, or when the user follows a link there. A page cannot set one for a name that others share, such as `co.uk` or `github.io`. |
| HTTPS only | A server that has asked for it with `Strict-Transport-Security` is asked over HTTPS, whatever a link says, and so are all names below 51 endings such as `.dev` and `.app` whose owners promise it. The long list of single sites that other browsers come with is not here. |
| Without HTTPS | A page that came over HTTPS gets no scripts, style sheets and data without it, and its pictures are asked for over HTTPS. This computer itself is as good as HTTPS. |
| Scripts and style sheets | They may come from anywhere, but have to be some: a picture is not run as a script, and with `X-Content-Type-Options: nosniff` the type has to be right. A style sheet has to be called `text/css`, but for old pages with sheets of their own origin. |
| Its own rules | A page can come with rules that take away more (`Content-Security-Policy`, in a header or a `<meta>`): from where it has scripts, styles, pictures and data, whether what stands in it may run, where its forms lead. They are kept as in Chromium, with nonces, sums, `'strict-dynamic'`, `upgrade-insecure-requests` and the event `securitypolicyviolation`. `integrity` on scripts and style sheets is kept too. |
| Other servers | Ports of servers that are not for the web, such as 25 for mail, are not asked. |

Which names people share is known from the
[Public Suffix List](https://publicsuffix.org). It is in `suffixes.omg`,
as of 23 December 2026; `mksuffixes.omg` makes a new one. A certificate
for `*.co.uk` is refused by the same list.

Addresses are read as the [URL Standard](https://url.spec.whatwg.org) says,
by one reader (`url.omg`) for the browser and for scripts: where two
disagree, one site can pass for another. The address of a server is
written in one way before anything is compared: small letters, `xn--` for
letters outside of ASCII, and `127.0.0.1` for `2130706433` and `0x7f.1`.
A name that is not possible is no address: one with letters that cannot be
seen, say, or one that would look different depending on what stands
around it. A name and a password in an address
(`https://me:secret@example.com/`) are taken out before the browser goes
there, so that the address bar never begins with something that looks like
another site. The server gets them when it asks for a login. Pictures, scripts and style sheets with such addresses are
not fetched, and `fetch()` refuses them.

What is missing here: rules in a `<meta>` count for the whole page, also
for what stands before it, and nothing is reported to servers
(`report-to`). The server of a picture that a style sheet asks for hears
of the page, and not of the sheet. A page from the web can still make the browser ask servers
in the home network, though not read their answers.

## HTTPS

`tls.omg` is a TLS client. `tls.connect(socket, host)` does the
handshake and returns a connection to `read`, `write` and `close`, or
`false`, with `tls.error()` saying why.

| | |
| - | - |
| Versions | TLS 1.3 and TLS 1.2. Nothing older. |
| TLS 1.3 ciphers | ChaCha20-Poly1305, AES-128-GCM, AES-256-GCM. |
| TLS 1.2 ciphers | ECDHE with ECDSA or RSA certificates, and ChaCha20-Poly1305 or AES-GCM. |
| Key exchange | X25519, P-256, P-384, P-521. |
| Signatures checked | ECDSA with P-256, P-384 and P-521; RSA PKCS#1 and RSA-PSS; SHA-256, SHA-384, SHA-512. |
| Extensions | Server name, ALPN (`h2`, `http/1.1`), extended master secret for 1.2, the authority's answer about the certificate (`status_request`). |

A second `ClientHello` is sent when the server asks for another curve,
keys are changed when the server asks (`KeyUpdate`), and a server that
falls back to 1.2 while claiming it could do better is refused, as the
standard requires.

The server's certificate has to stand up before a byte of the page is
asked for. `x509.check(certificates, host, now)` wants all of this:

- A chain of signatures from the server's certificate to one of the
  118 authorities in `roots.omg`, each one checked. Servers that send
  their certificates out of order, or send extra ones, are coped with.
- Every certificate in the chain within its dates.
- Every certificate above the server's own marked as an authority. One
  on the list may leave that out when it signed itself and is of the
  first version, or says that it signs certificates, as with `openssl`.
  Do not put a device's certificate of that kind on the list.
- The limits an authority sets on the length of the chain below it, and on
  the names in it, kept. Names in the chain are compared with limits
  for half a second at most (5,000,000 bytes).
- The host among the names the certificate is for. `*.example.com`
  covers `www.example.com` and nothing deeper; an IP address has to be
  listed as one.
- The certificate allowed to be used for a server, when it says what
  it may be used for, and so every certificate above it; and its key
  allowed to sign.
- No condition in any of them that is marked critical and that this
  browser does not know.
- Keys of a kind the browser knows, and RSA keys of 2,048 bits or more.
- At most 50 signatures to check on the way. Certificates that share a
  name and a key can each stand above any other, and seven of them make
  13,699 chains to try.

A chain that was good is remembered until the first of its certificates
runs out.

Then comes the question whether an authority has taken one of these
certificates back since, because its key was stolen, say. `revoked.omg`
answers it, in this order:

1. **The server's own proof.** The browser asks every server to send along
   what its authority says about its certificate today (OCSP stapling). A
   bad answer ends the connection. A good one from the last 24 hours
   settles the matter for that certificate, an older one only when its
   list cannot be had. An answer counts when the authority signed it, or somebody
   with a certificate from it for just this work, when it is about this
   certificate, and when it is not out of date. A certificate that
   promises such an answer ("must staple") is refused without one.
2. **The authority's lists.** For the server's certificate, and each one
   above it but the last, the browser fetches the list whose address is
   in the certificate, before it asks for the page. The list has to be
   signed by the issuer, be the right piece of a list that was cut into
   many, and not be out of date; one with a critical condition that the
   browser does not know is not used. Lists are kept for a day while the
   browser runs, and not traded for older ones. They are fetched over
   plain HTTP, without cookies, and may have 8 MB. When an issuer above
   the server's own certificate was revoked, another chain that leads past
   it will do.

When neither gives an answer, the page is shown. All lists of one
connection together may hold it up for five seconds, and one that could
not be had is not tried again for ten minutes. The browser never asks an
authority about a single certificate, because that would tell it who
visits which site. The reasons, and what this does not protect from, are
in [decision 14](adr/0014-revoked-certificates.md).

A signature counts only when it is written the one way the standards
allow: ECDSA's two numbers in the shortest DER and nothing after them,
RSA's exactly as long as the key, RSA-PSS with a salt as long as its
hash. RSA keys have at most 8192 bits and an odd exponent of 3 or more
with at most 40, because a server that sent a much larger key could
keep the browser busy for minutes.

What fails is said plainly, on the page shown in place of the one asked
for: "its certificate is for example.org, not for example.com", "its
certificate ran out on 1 March 2024", "its certificate was issued by
Some Authority, which this computer does not know", "its certificate
(example.com) was revoked by Some Authority on 5 January 2027".

`roots.omg` is Mozilla's list as packaged by the curl project. To bring
it up to date:

```sh
curl -O https://curl.se/ca/cacert.pem
omg tools/browser/mkroots.omg cacert.pem tools/browser/roots.omg
```

The big-number arithmetic keeps a number as a list of 28-bit pieces,
so that the product of two pieces and a few carries fit an OMG int,
and multiplies with Montgomery's method for every modulus. SHA-512
needs unsigned 64-bit words, which OMG does not have; it works on
pairs of 32-bit halves.

This is a browser's TLS, written to be read. It has not been reviewed
by anyone who breaks such things for a living, and some of it takes a
time that depends on its secrets. See also
[what is not there](#what-is-not-there).

### What takes a time that depends on secrets

Whoever can time a computation closely enough, or watch which parts of
memory it touches, can learn something about the numbers in it. The
browser itself has few secrets to learn. It never signs anything and has
no key that lasts: the secret of each key agreement is made for
one connection, used for two multiplications and dropped, so there is
no second connection to compare the first with. Checking certificates
and signatures works on public numbers only.

The keys that scripts make with `crypto.subtle` are another matter: one of
them may sign thousands of times. So `pairs.omg` takes the same steps for every
key, and mixes what it multiplies with chance.

| Part | Its secret | Does its time depend on it? |
| ---- | ---------- | --------------------------- |
| Key agreement on P-256, P-384 and P-521 | the connection's key | **Yes.** One doubling for each bit from the highest that is set, and one addition for each bit that is 1. A P-256 key with one bit set takes 3.7 ms, with nearly all set 9.0 ms, half as long a key 2.1 ms. Twelve random keys lay 6.5% apart (P-384: 6.8%, P-521: 6.2%). Used only when a server asks for these curves. |
| Key agreement on X25519 | the connection's key | **A little.** The same steps for every key, but an `if` for each bit decides whether two numbers change places, and an `if` after each addition and subtraction whether the result has to be corrected. Keys chosen to differ as much as possible were 1.2% apart; no difference was seen among twelve random ones. |
| Keys of scripts on P-256, P-384 and P-521 | the script's key | No difference was seen: a key with one bit set, with nearly all set and half as long a key took the same 6.9 ms (P-384: 17 ms, P-521: 44 ms), twelve random ones lay within 0.3%. An addition and a doubling for each bit, whatever it is. |
| RSA with a key of a script | the script's key | No difference was seen between powers with one bit and with all bits set (11 ms each). Four squarings and one multiplication for each four bits, but which of 16 numbers is multiplied depends on them, and so the memory touched. The power is another one each time. |
| AES | the connection's keys and the data | **Not the number of steps, but the memory touched.** Each byte of the state picks an entry of a 256-entry table. A program on the same machine that can watch the processor's cache could work out the key. |
| The hash of AES-GCM | the hash key and the data | As AES, with a table of 16 entries. |
| ChaCha20 | the connection's keys | No. It only adds, turns and XORs words. |
| Poly1305 | the record's one-time key | One `if` at the very end, whether to subtract the modulus once more. |
| SHA-2, HMAC, HKDF | the keys derived from the shared secret | No, only on how long the input is. |
| Comparing a record's tag | the right tag | No. All 16 bytes are always compared. |
| Comparing the server's `Finished` | the right value | Yes, `!=` may stop at the first byte that differs. A wrong one ends the connection, so there is one guess for each key. |
| Taking the padding off a TLS 1.3 record | how long the padding is | Yes, it is counted byte by byte. |

X25519 and ChaCha20-Poly1305 come out best, and they are what the
browser asks for first. A server may choose otherwise, and many choose
AES.

The times are from `tests/browser/timing.omg`, which prints them for the
machine it runs on: a Linux x86-64 build, each secret timed seven times
in turn with the others, the quickest counted. It sees about 1%. The
effects of the cache were not measured; that they are there follows from
the tables. Nor was a build for ARM or one through a C compiler, which is free
to turn any of this into something else.

## HTML

`html.parse(bytes)` gives a document: a tree of
dicts, an element having `tag`, `attrs` and `kids`.

The parser (`tree.omg`) follows the HTML standard step by step, also for
text that is in disorder, so that a page becomes the tree that it becomes
in other browsers. End tags may be missing (a `<p>` ends at the next
block, an `<li>` at the next `<li>`), `<html>`, `<head>` and `<body>`
appear whether written or not, `<b><p>x</b>y` makes two `<b>` ("adoption
agency"), and what stands in a table outside of its cells goes in front
of it. All 2,125 named character references are known (`entities.omg`).

The parser reads UTF-8. Pages in the 38 other encodings of the
[Encoding Standard](https://encoding.spec.whatwg.org) (Shift_JIS, GBK, Big5,
EUC-KR, KOI8-R, Windows-1251 and so on) are turned into that first, by
`charsets.omg`. Which one it is says a byte order mark, else the server's
header, else `<meta charset>` or an XML declaration; when nobody says
anything, it is UTF-8 if the page can be that, else Windows-1252. Scripts and
style sheets that say nothing are in the encoding of their page. In such a
page forms are sent in its encoding too (or in that of `accept-charset`), and
so is what follows the `?` in its links; a character that the encoding does
not have is sent as `&#8364;`. The text of a page is never looked at to guess
in which language it might be, as other browsers do.

It can be stopped. `tree.go_on()` reads as far as the next script and
returns it; `tree.write(bytes)` puts text where the parser stands, which is
what `document.write()` does. That text may end anywhere, in the middle of
a tag too: what cannot be read to its end waits, and is read again from
its beginning when there is more. Scripts change the tree between two
steps, so the parser asks where its open elements are now (`look_again()`),
and tells what it has made since the last time (`news()`), for the numbers
and styles that `dom.omg` keeps.

In a few places Chromium leaves the standard, and here the standard is
followed: which end tags close a `<form>` in a `<template>`, `<caption>`
and rows in a `<template>` after a `<title>` or `<base>`, zero bytes and
`&#13;` before the body begins, and `</foreignObject>` outside of a
drawing.

### Old pages

A page without a `<!doctype>`, or with one of some fifty old ones, was
written for browsers of the nineties, and all browsers still lay it out
by their rules ("quirks mode"). `html.rules_for()` tells which rules a
doctype stands for: 0 today's, 1 today's with lines as low as they were
then, 2 the old ones. In an old page here:

- `<body>` is at least as high as the window, and a height of `50%`
  finds something to be half of, through all the boxes around it that
  have no height of their own;
- a line is as high as what stands on it, whatever `line-height` the
  block around it has;
- the margins that `<p>`, headings and lists have by themselves are left
  out at the top of the page and at the top and bottom of a cell;
- a table does not take the font and the alignment of what is around it,
  its `height` counts its borders, and pictures in a cell stay side by
  side;
- colours may lack their `#` and lengths their `px`, and names of
  classes and ids are the same in capitals;
- scripts find `document.compatMode` to be `BackCompat`, and it is
  `<body>` that scrolls.

## CSS

Style comes from the browser's own sheet, `<link rel="stylesheet">`,
`<style>`, `style="..."` and the old attributes (`bgcolor`, `width`,
`align`, `cellspacing`, `<font>` and the like), put together by the
rules of the cascade: origin, `!important`, layers, specificity, order.
Rules may stand inside of rules, with `&`.

**Selectors**: tags, classes, ids, `*`, attributes (`[a]`, `=`, `~=`,
`|=`, `^=`, `$=`, `*=`, with `i`), the four combinators (space, `>`,
`+`, `~`), `:first-child`, `:last-child`, `:only-child`,
`:nth-child()` (also with `of`) and its relatives, the `-of-type`
family, `:root`, `:scope`, `:empty`, `:not()`, `:is()`, `:where()`,
`:has()`, `:lang()`, `:dir()`, `:link`, `:checked`, `:disabled`,
`:enabled`, `:required`, `:optional`, `:read-only`, `:read-write`,
`:placeholder-shown`, `:open`, `:modal`, `:defined`, `:valid`, `:invalid`,
`:user-valid`, `:user-invalid`, `:in-range`, `:out-of-range`,
`:indeterminate`, `:default`, `:hover`, `:active`, `:focus`,
`:focus-visible`, `:focus-within`, `:target`, `:state()`, those for shadow trees
(`:host`, `:host()`, `:host-context()`, `::slotted()`, `::part()`), and `::before`, `::after`
(with `content`: texts, pictures, `attr()`, counters, quotation marks)
and `::marker`. `selector()` in `@supports` and `CSS.supports()` in a
script say what this browser knows. `:visited` is understood and never
true, so that no page finds out where you have been. A selector that the
standard calls wrong takes its whole rule with it, as it should: `a:foo, b`
styles nothing.

**At-rules**: `@media` (Media Queries Level 4, with `or`, `not` in brackets
and ranges such as `(400px <= width < 900px)`; `queries.omg`), `@supports`, `@import`
(with `layer()` and `supports()`), `@namespace`, `@layer`, `@counter-style`, and
`@property`, whose `syntax` is not checked. `@import` and `@namespace` count
only at the top of a sheet.

**Values**: `px`, `em`, `rem`, `ch`, `ex`, `%`, `vw`, `vh`, `pt` and the other
absolute units, `calc()` with `min()`, `max()`, `clamp()`, `round()`,
`sin()`, `sqrt()` and the others that count, for lengths and for plain
numbers and angles, `var()` with custom properties, `env()` (a window
has no notch, so what it asks for is 0), `inherit`, `initial`,
`unset`, `revert`, `revert-layer`, also for `all` properties at once; colours by name, in hex, `rgb()`, `hsl()`, `hwb()`, `lab()`,
`lch()`, `oklab()`, `oklch()`, `color()`, `color-mix()`, colours made from
others (`rgb(from red r g b / 50%)`), `currentcolor`, `light-dark()`. What
a screen cannot show is cut off at once, so that a mix with such a colour
comes out a little different from other browsers.

**Properties**:

| | |
| - | - |
| Boxes | `display` (block, inline, inline-block, list-item, none, flex, inline-flex, grid, the table values, contents), `position` (static, relative, absolute, fixed, sticky), `float`, `clear`, `width`, `height`, their `min-` and `max-`, `box-sizing`, `margin`, `padding`, `border` and its parts, `inset` and `top` to `left`, `z-index`, `overflow`, `overscroll-behavior`, `scrollbar-width`, `visibility`, `aspect-ratio`, `clip-path` (`inset()`, `circle()`, `ellipse()`, `polygon()`, `rect()`, `xywh()`), `clip`, `pointer-events` |
| Text | `font` and its parts (`font-variant` changes nothing), `font-stretch`, `font-synthesis`, `font-optical-sizing`, `font-variation-settings`, `line-height`, `color`, `text-align`, `text-indent`, `text-decoration`, `text-transform`, `letter-spacing`, `direction`, `unicode-bidi`, `white-space`, `word-break`, `line-break`, `overflow-wrap`, `hyphens` (`auto` is as `manual`), `text-overflow`, `-webkit-line-clamp`, `vertical-align` |
| Paint | `background` and `mask` with any number of layers and all their parts (pictures; `linear-`, `radial-` and `conic-gradient()`, repeating ones too, mixed `in` any space; `background-clip: text`; `mask-composite`), `border-radius` (each corner, also as an ellipse), `outline`, `box-shadow`, `text-shadow`, `filter` and `backdrop-filter` (every function but `url()`), `opacity`, `object-fit`, `object-position`, `image-rendering` |
| Moves | `transform` (every function; what turns a box out of the page is seen from straight ahead, without perspective), `translate`, `rotate`, `scale`, `transform-origin`, `backface-visibility` |
| Drawings | what SVG adds: `fill`, `stroke` and its parts, `clip-path: url()`, `mask`, `filter: url()`, `marker` and the others, from attributes and from style sheets |
| Lists and tables | `list-style` (every style with a name, texts, pictures), `counter-reset`, `counter-set`, `counter-increment`, `quotes`, `border-collapse`, `border-spacing`, `caption-side`, `table-layout` |
| Flexbox | `flex` and its parts, `flex-direction`, `flex-wrap`, `justify-content`, `align-items`, `align-self`, `align-content`, `order`, `gap` |
| Grid | `grid` and `grid-template` with all their parts (`repeat()`, `fr`, `minmax()`, `fit-content()`, names of lines, areas), `grid-auto-columns`, `-rows` and `-flow`, `grid-column`, `grid-row`, `grid-area`, `gap`, the alignments of flex boxes and `justify-items`, `justify-self`, `place-items` and the like |

The logical names (`margin-inline-start`, `padding-inline`,
`float: inline-end` and so on) mean left or right by the `direction` of
the element, and the `dir` attribute, `<bdi>` and `<bdo>` set that as the
HTML standard says, `dir="auto"` from the first letter.

A declaration that is not understood is dropped, as the standard says,
so an earlier one that is understood stays in force. `grammar.omg` has for
each property what it may be, and `css.omg` asks it before it takes a value:
`width: 10` or `color: red blue` changes nothing. Only the browser's own
sheet is not asked about. Names that begin with `-webkit-` are taken where
Chromium takes them, those with `-moz-` never.

`contain`, `content-visibility`, `will-change`, `perspective`,
`transform-style`, `isolation` and `mix-blend-mode` count for what they
do to the boxes around them: which box a placed one is measured from,
and what is drawn as one pile. Nothing is mixed by `mix-blend-mode`, and
`contain: size` leaves a box the size it has.

**Counters** (`counters.omg`) are counted once through the page, in the
order of the tree: the numbers of lists are one of them, `list-item`.
The styles of numbers include those of `@counter-style`, and the
quotation marks are those of the language of the text around them.
Numbers in Chinese, Korean and Armenian go up to 9,999, and to plain
digits after that.

Matching does not try every rule on every element. Rules are indexed
by the id, class or tag at the right end of their selector, and an
element looks only at the rules filed under its own.

**States** such as `:hover` change while nothing else does. `states.omg`
notes on the elements which of them hold. For each state the sheets are
asked about, `css.omg` keeps the compounds that ask (`a.item` of
`a.item:hover > b`), so that the mouse can cross a page without any work as
long as no rule cares for what it is over. When one does, the styles of that
element and of what is below it are worked out again (`css.renew()`), of
those beside it too when the state stands before `+` or `~`, and of the
whole page when it stands in `:has()`. If only colours, shadows, outlines and
the like have changed, the new ones are written into the boxes that are there,
and the page is not laid out again.

## Layout

`layout.build(doc)` turns the styled tree into a tree of boxes;
`layout.layout(root, width, height)` gives every box a place.

- **Blocks** stack down the page, with margins that collapse, `auto`
  margins that centre, and percentages of the box around them.
- **Lines**: text is cut into words, words are measured with the font
  and put on lines, with `text-align`, `white-space`, inline boxes with
  borders and padding of their own, inline-blocks and pictures in the
  line, and `vertical-align`. Where a line may end within a word
  `breaks.omg` says, see [below](#where-lines-end).
- **Floats** go left and right and lines shorten to pass them; `clear`
  moves below them.
- **Tables** (`tables.omg`) give columns widths from what the cells
  hold, in the automatic way and the fixed way, with `colspan`,
  `rowspan`, `<col>`, captions, and collapsed or separate borders. The
  standard leaves much of this open; where it does, tables come out as
  in Chromium.
- **Flex boxes** (`flex.omg`) in rows and columns, forwards and
  backwards, growing, shrinking, wrapping, and aligned in every way,
  by their first or last lines of text too.
- **Grids** (`grid.omg`, `tracks.omg`) with columns and rows from a
  template, `repeat(auto-fill, ...)`, lines with names, named areas,
  items on the lines they ask for or in the first free place (`dense`
  too), items over several columns and rows, and rows and columns that
  are added when the template has too few.
- **The page itself**: `<html>` is a box like others and may have
  margins, a width and a frame. Its background, or that of `<body>` if it
  has none, is painted behind the whole window.
- **Boxes of a fixed shape** (`aspect-ratio`, and pictures, which have
  one of their own), with limits of width and height that keep it.
- **Positioned boxes**: relative, absolute against the nearest
  positioned box, fixed against the window, or against a box around it
  that is moved, turned or filtered.
- **Boxes that scroll** (`rolls.omg`), with `overflow: auto`, `scroll`
  or `hidden`. What is in one is laid out as if there were no end, and
  only drawn elsewhere, so scrolling lays nothing out again. How far one
  is scrolled is kept on its element. The wheel moves the innermost box
  below the pointer that can still go that way, then the one around it,
  then the page; while the wheel keeps turning it stays with the one that
  it began with, and `overscroll-behavior` ends the chain. A sticky box
  is moved along until it meets the end of the box around it. The bars
  are thin, lie over the content and take no room, as on a phone; they
  can be dragged, and a press beside the thumb goes on by a page.
- **Buttons, fields, menus, boxes to tick, sliders and bars**
  (`controls.omg`) have the sizes and looks they have in Chromium until
  the page says something else about them. A menu that shows several
  lines scrolls with the wheel and with a mouse that is dragged past its
  end; with `multiple` a drag, Ctrl and Shift choose more than one.
  Which are chosen is kept on the options (`menus.omg`), so that it
  stays right when a script puts others in between.

What a box is asked for most is its width when nobody says one: how
wide it is with every line as long as it can be, and with as many
breaks as possible. `intrinsic()` answers both and keeps the answers
in the box, because flex boxes, grids and tables inside of each other
ask again and again.

The places were compared with Chromium's on pages of two to six boxes
made up at random, some thousands of them, and what differed was cut
down until the reason could be seen. Of a hundred such pages, about 97
come out with every box in the same place to a fifth of a pixel, of
those with grids about 95, and about 78 of those with tables. The lines
of words, spaces and elements with edges break in the same places in 99
of a hundred. What is known to differ:

- a percentage of a height that itself depends on what is inside of it,
  in some flex boxes and grids of a fixed shape;
- `repeat(auto-fill)` with percentages, in a grid as wide as its content;
- letters are whole pixels wide here, so a line of text is up to a few
  pixels longer or shorter;
- tables with an `aspect-ratio`, and rows without a cell in a table that
  has a height;
- a break beside spaces that are kept (`pre-wrap`) in an element with
  padding;
- `subgrid` and `justify-items: baseline` are not understood.

**From right to left.** Hebrew, Arabic and the like are kept in the order
in which they are read. Lines are filled in that order, and then the
pieces of each are put where Unicode's rules for mixed text want them
(`bidi.omg`), with the edges of inline elements at their own ends. In an
element with `direction: rtl` lines begin at the right, and so do
blocks that are narrower than their room, the bullets of lists, the
columns of tables and grids, the rows of flexboxes, and the text of
form fields. Arabic letters join (`shaping.omg`). A block in which
nothing runs to the left takes no part in this and costs nothing more.
A large article of 30,000 Hebrew words is laid out in half a second.

What does not have room for itself there sticks out at the right, not at
the left, because the window cannot scroll to the left of the page.

**Text from an input method.** While the keyboard writes Chinese, Japanese,
Korean, Vietnamese or Amharic, the keys go to it before the page hears of them, in every field
but those for a password, in the bar for the address and in the one that
looks for text. What is not finished stands underlined where it will be,
but is not in the field yet. When it is, scripts are told in the order of
Chromium: `compositionstart`, `compositionupdate`, `input` with the text and
`isComposing`, `compositionend`. They hear nothing before that, neither of
the text while it changes nor of the keys.

Boxes point at their children and never back at their parent. OMG
frees a value when the last reference to it goes, and two values that
point at each other would never go. Where a box has to name one around it,
it says its number.

### Where lines end

A line can always end at a space, a `<wbr>`, and before and after a picture
or an inline-block. Within a word it may end where Annex 14 of the
Unicode standard lets it: after a hyphen, between two Chinese characters,
but not before a full stop or after an opening bracket. `breaks.omg` knows
the class of each character and the rules, and it agrees with all 19,338
lines of the standard's own test. For two characters of ASCII it has the
simpler rules of Chromium, in which nothing ends after a slash.

Most words have nothing in them that would let a line end, so
`text_items()` in `layout.omg` only marks those that might. When the
whole of a paragraph has been taken apart, `cut_words()` looks at the marked ones
again, each with all that belongs to it, also from the elements beside
it: in `(<b>a</b>-b)` a line may end after the hyphen.

`line-break` makes the rules for Chinese and Japanese stricter or
looser, `word-break: keep-all` keeps the words of those languages and of
Korean together, and `break-all` cuts between any two letters. `lang`
counts too: in Chinese text the curly quotation marks open and close like brackets.
A word that is too long is cut only where `overflow-wrap` says so, and then
after the last letter that fits. A soft hyphen (`&shy;`) shows a hyphen if
the line ends there.

This was compared with Chromium on tens of thousands of texts and 6,000
pieces of HTML made up at random. What differs still:

- Chromium looks at what stands before a place only back to the beginning of the
  line. A hyphen that begins a line therefore holds what follows, and `--é`
  may end after its first hyphen. Here it does not matter where the line began.
- Where a line has no room for a single letter, a soft hyphen or U+200B
  after a letter gets a line of its own in Chromium if `overflow-wrap` is
  `anywhere`, and so does a kept space in an element after a picture.
- The narrowest that a block can be (`min-content`) is a few pixels more in
  Chromium when its last word is followed by an empty element with padding.
- Thai, Lao, Khmer and Burmese, which put no spaces between words, need a
  dictionary to be cut between them. Here their words stay whole.
- `hyphens: auto` finds no places for hyphens by itself.

## Letters

`font.omg` looks in the system's font folders (`/usr/share/fonts`,
`/usr/local/share/fonts`, `C:\Windows\Fonts`) for TrueType files, and
for a `font-family` list picks the first family it has, in the weight
and slant asked for; `serif`, `sans-serif` and `monospace` stand for
whichever of the usual families is there. A letter's outline is lines
and quadratic curves. To draw it, the outline is scaled, the curves
are cut into short lines, and for every pixel the part of it inside
the outline is worked out exactly, which gives smooth edges without
drawing large and shrinking. Each letter at each size is drawn once
and kept, and so are the words of scripts whose letters join or carry
marks. A character the chosen font lacks is looked for in the
others. Emoji are drawn in colours, with the font of OMG. On a system without fonts the browser takes those that come with
OMG, and with `OMG_FONTS=FOLDER` in the environment it takes them from
that folder only.

There is no hinting, and the browser does not use the kerning that
`font.omg` can read for writing from left to right. Fonts whose outlines
are in the CFF format (most `.otf` files) are drawn too, with `cff.omg`.

### Fonts that a page brings along

`webfonts.omg` has the faces that `@font-face` and `new FontFace()`
declare. TrueType, OpenType, WOFF and WOFF2 files can be read; of the
addresses under `src` the first is taken whose `format()` and `tech()`
the browser knows and whose file is good, and `local()` finds a font of the
system by its full name.

A family may have many faces. The rules of CSS Fonts 4 choose among them:
first by width, then by slope, then by weight, and what a face says of
itself may be a span (`font-weight: 100 900`). If several say the same, the
last one counts. Among those that are left each letter goes to one that has it in its
`unicode-range`, and if none has, to the next family. A file is fetched when a
letter is to be written in it and not before, so of a font in twenty pieces
a page in English costs one. In the meantime the next font that has the letter stands in,
whatever `font-display` says.

A font with axes (`wght`, `wdth`, `slnt`, `opsz` and others) is drawn just as
the style wants it, within the span that the face names;
`font-variation-settings` has the last word. Without such axes bold and
leaning letters are made from the plain ones, unless `font-synthesis` forbids
it or the face is a bold one itself. `size-adjust` and the three `-override`s hold.

Where `line-height` is `normal`, a line is as high as its fonts say, each
part rounded to whole pixels, and higher when a letter comes from a font
that needs more room.

Fonts are asked for as other browsers do: with the origin of the
page, and those of another site can only be used when their server says so
(`Access-Control-Allow-Origin`). `font-src` of a `Content-Security-Policy`
is obeyed. A page is loaded, for its scripts, when its fonts are there.

Different from Chromium: a font that stands in the page itself (`data:`) or is known
from before is there at once, not a moment later; a face keeps its
`FontFace` when some other rule of its sheet changes; what a script changes
of a face in use can be seen at once. There are no ligatures of Latin letters, so fonts that write
a picture for a word (such as Material Icons) show the word; no colours in fonts;
no `font-size-adjust`, `font-feature-settings` and `font-palette`.

## Pictures

`image.decode(bytes)` returns `[width, height, pixels]`, four bytes a
pixel.

- **PNG**: every colour type and bit depth, palettes, transparency,
  interlacing. The first frame of an animation.
- **JPEG**: baseline and progressive, grey, colour and four inks, every
  subsampling, restart markers, the usual tables when a file leaves them
  out. The pixels are those of libjpeg, to the last bit.
- **GIF**: with transparency; the first frame of an animation.
- **WebP**: lossy and lossless, with transparency; the first frame of an
  animation. The pixels are the ones that Chromium shows. Colour
  profiles are not looked at, here or in the other kinds.

A file that ends early shows the rows that it has, and is clear below
them. `image.upright(bytes)` also turns a photograph the way the camera
was held, which JPEG and PNG files note in an Exif block. The browser
shows every picture like that; `image-orientation` in CSS is not known.

- **SVG**: files, and `<svg>` in the page itself, whose shapes take
  part in the page's style sheets. Shapes, paths, strokes with dashes and
  markers, gradients, patterns, clips, masks, filters, `use` and
  `symbol`. A drawing is drawn anew for each size and so is always sharp.
  It gives up after four seconds, with what it has by then.

`pictures.omg` puts them in their places: as an `<img>`, as an `<svg>`,
as a background and as a mask. Dots are scaled to the size the page gives
them, by averaging when made smaller. Each size is kept as long as it is
in use.

`sources.omg` chooses the file when a page offers several (`srcset` with
`2x` or `640w`, `sizes`, the `<source>` elements of a `<picture>`): the first
that has a dot for each pixel, else the finest there is. When the window
changes its size another one may be right, and is fetched. A file for finer
screens counts as smaller than it is.

All pictures of a page are asked for [at once](#many-requests-at-once), those that can
be seen first. The page is shown as soon as its style sheets are here, and each picture
when it has come. Those with `loading="lazy"` are only asked for when they are less than
1,250 pixels away from what the window shows. Scripts can load one before the page shows it (`new Image()`,
`decode()`) and hear how it went. What has been fetched for a site is there at
once the next time. `images.omg` keeps count of all that.

In the place of a picture that cannot be had stand a small sign and its words
(`alt`). Nothing stands there while it is on its way, nor when `alt` is empty.

## Drawing

`paint.omg` walks the boxes in the order CSS lays down (piles with a
`z-index` below zero, backgrounds and borders, floats, lines, positioned
boxes, piles by `z-index`; what has the same place in that goes by the
order of the tree) and writes a display list: fill this rectangle, draw this
run of text here, this picture there. `canvas.omg` carries the list out
into the bytes of a picture and hands that to `window_draw`. Scrolling
carries out the same list at another offset, with nothing laid out
again, and entries above or below the window are passed over. That holds
for boxes that scroll inside of the page too: the list says "from here on
this box cuts off, and all moves with it", and how far is looked up when
the list is carried out.

An element in the middle of a line that is placed by position, or
see-through, is left out when its line is drawn, and comes in its turn
among the piles; so words in a `position: relative` lie above a background
that is placed behind them. A line that is too long for `text-overflow`, or
the last one that `-webkit-line-clamp` lets show, is cut off when it is
drawn: the layout, and what scripts measure, know the whole text.

`clip-path` and `clip` (`clips.omg`) cut a box and all that is in it
along an outline, the way round corners do.

Two things in the list are done with what is on the screen already. Before
something is drawn into round corners, the corners are kept, and put back
after it as far as they lie outside of the curve; so everything ends at
the curve, whatever it is. And before a box that is see-through as a whole
is drawn, what is there is kept, and the two are mixed after it.

What goes through a filter or a mask is a picture of its own first. The
canvas does not know "see-through", so that picture is drawn twice, on
white and on black: where the two differ, something shines through, and
by how much they differ says how much. `backdrop-filter` in there needs to
know this before the picture is finished; then the two are begun anew
with what was found out. The result of a filter is kept with the entry of
the list, so that scrolling does not blur anything a second time.

The same list answers "what is under the pointer": the last entry
drawn at a point that belongs to a link or a form control. What lies
outside of a shape, of a box that cuts off or of round corners is not
met, and neither is what says `pointer-events: none`.

## What moves

`transition` and `animation` with all that belongs to them, `@keyframes`,
`@starting-style`, and animations that scripts make are one thing here
(`motion.omg`): an animation has an effect, the keyframes and times of one
element or of its `::before`, `::after` or `::marker`, and a clock that it
goes by. Whenever the style of an element is worked out, `motion.omg` sees
what it was and what it is to be. Transitions and animations begin and end
there, and what comes back is the style with what moves in it: first
animations, as declarations before those that are `!important`, then
transitions, as those that beat all. So `em`, `var()`, `inherit` and what
children take from their parent come out as they should. While something
moves, only the elements on which it does have their styles worked out
again, without looking for rules, and their children when they inherit it.

What lies between two values is known for every property that CSS says can
be mixed. The figures are those of Chromium to the last digit most of the time,
because pages compare them: colours in 8 bits, multiplied with how solid they
are; angles, lists of `transform` pair by pair, and matrices for what does not
fit; what cannot be mixed changes in the middle. Not the same: colours that
are not written in the old ways (`oklch()`, `color()`) are mixed in sRGB here.

The clock goes on once for each picture (`frames.omg`). First what is
over is told (`transitionend`, `animationiteration`, `finish` and the like, in
the order of Chromium), then come the functions of
`requestAnimationFrame()`. When nothing moves nobody waits for a picture, and a page
without any `transition` or `animation` never comes to this code. Pictures come not at all
when the window is put away (`document.hidden`), and what runs on
elements that are hidden or out of the page is only looked at when it ends. A
page whose pictures take longer than a sixtieth of a second gets a pause as
long after each of them, so that there is time for the user.

Most of what moves on pages is `opacity` or `transform`, or a background.
For that nothing is laid out, and not even the page painted again: all that
belongs to such an element is one entry of the display list, `[28, ...]`, which
alone is written down anew (`stir()` in `paint.omg`), and only the places where
it was and is are drawn, up to six rectangles. On a page like that of a newspaper
with one spinner, in a window of 1000x800, that takes 1.1 ms for a picture, 7 % of
a processor at sixty a second. With everything painted again it was 17 ms, and
the processor was busy all the time.

`--screenshot` and `--dump` show a page when what has an end has ended: at
once on a page without scripts, while scripts see the time go by. What never ends is not
waited for. `prefers-reduced-motion` is `no-preference`, for the desktop has no
such setting.

## JavaScript

Pages run their scripts. The engine is in `tools/browser/js/` and
knows nothing about pages: `js/run.omg` is the engine alone, a
program that runs script files from the command line. `dom.omg` gives
it the page.

```sh
omg --build tools/browser/js/run.omg jsrun
./jsrun script.js
```

### The engine

A script is read into a tree (`parse.omg`), the tree is turned into
code for a stack machine (`compile.omg`), and `core.omg` runs that
code: one loop, `exec`, with a branch for each of 122 instructions.
A function that holds other functions keeps its variables in
environment records, lists that point at the one outside them, so a
closure is its code and the record that was current when it was made;
other functions keep theirs in a list of registers.

A JavaScript value is an OMG value, told apart by `type_of`:

| JavaScript | OMG |
| ---------- | --- |
| `undefined` | none |
| `true`, `false` | a bool |
| a number | a float, always |
| a string | a string |
| a `BigInt` | a dict: `{"0n": an int}` below 2^62, or a list of 28 bits each in place of the int |
| an object | an int: its place in the list `H`, the heap. `null` is 0. |

Because an object is a number and not a reference, objects can point
at each other in every direction without OMG's reference counts ever
seeing a loop. Each entry of `H` is a small list: what kind of object
it is, its prototype, a dict of its properties, and what its kind
keeps (an array's items, a function's code, a Map's entries).

A call from script to script does not go deeper in OMG: the caller's
state is put on a list and the loop goes on in the callee, so deep
recursion in a script ends with a `RangeError` and not with the
browser's own stack ([limits](#scripts-that-do-not-end)). Generators and `async` functions are frames that
can be set aside and taken up again. An exception is an OMG error
that `exec`'s caller catches and hands to the nearest `try`.

What the language has: ES2017 and most of what came after, among it
modules with `import()`, `import.meta` and `await` outside of functions,
classes with fields, private names, static blocks and `super`,
destructuring, spread, template literals and tagged ones, generators
(also asynchronous ones), `async` and `await`, `for await`, the methods
of iterators, optional chaining, `??`, getters and setters, properties
that cannot be assigned to (which strict code is told),
symbols, `Proxy` and `Reflect`, `Map`, `Set` and the weak ones, typed
arrays and `DataView`, promises, `JSON`, `Date`, `with`, labelled
statements, `BigInt`, and regular expressions with every flag of ES2025: `\p{...}`
for all properties of Unicode 17, sets of the flag `v` with `&&`, `--` and
`\q{...}`, look-behind, named groups, and flags for a part (`(?i:...)`).
What it does not have is listed [below](#what-is-not-there).

No other value is a dict, so a `BigInt` is told from the others by `type_of` as
they are, and the instructions look for one only where they have found that they do not
have two numbers: a script without them is as fast as before. Equal ones are
equal dicts, whichever way they were made. `big.omg` does the sums: by hand
for short numbers, and with fewer products for long ones (Karatsuba's way to multiply,
Burnikel's and Ziegler's to divide), so that a million bits are multiplied in 0.4 s and
written as digits in 0.8 s. A `BigInt` has at most 67,108,864 bits (2^26; Chromium
allows 2^30), and one that would be longer is a `RangeError` before anything is
worked out. Long sums can be [stopped](#scripts-that-do-not-end) in their middle.

A regular expression is read by `pattern.omg`, which names a mistake with
Chromium's words, and written as a program for a small machine
(`matcher.omg`) that tries one way after another. The machine keeps the
places it can go back to in a list of its own, so that a long text needs no
deep calls. Some patterns, such as `(a+)+b`, would try for years: after 30
million steps (3 to 6 seconds) a search ends with an `Error`, and with a
`RangeError` when it has more than 4 million places to go back to. Other
browsers have no such end; the page is told, and stays alive.

Capital and small letters are right for all alphabets, with the rules of
Greek (whose capitals lose their accents), Turkish, Azerbaijani and
Lithuanian when a script asks `toLocaleUpperCase("el")` or an element says
`lang="el"`; `text-transform: capitalize` knows the Dutch `ij` too.

With `Intl` a script writes numbers, prices, units, lists, "in 3 days", durations and
the names of countries as a language does, in 441 languages and countries: `NumberFormat`,
`ListFormat`, `RelativeTimeFormat`, `DurationFormat`, `DisplayNames`, and `PluralRules` for the
form of a word that goes with a number (219 languages). `Locale` takes the name of a
language apart, and `toLocaleString()` of numbers and lists goes the same way.
`DateTimeFormat` is [not there](#what-is-not-there).

`Collator` and `localeCompare()` put texts in the order of a language: in Swedish `å` comes
after `z`, in German `ä` stands with `a`, or with `ae` as in a phone book, and Chinese
characters go by their sound or their strokes. 5,000 names are sorted in 50 to 200
thousandths of a second. `Segmenter` cuts a text into characters as a reader sees them, words and
sentences, by the rules of Unicode 17. Thai, Lao, Khmer, Burmese, Chinese and Japanese are
written without blanks; there words are found with the lists of Chromium.

The data come from Unicode's CLDR and take 1.9 MB of the program, packed, and 1 MB of the fonts
beside it. A language is unpacked when a script first asks for it.
[`tools/browser/intl/`](../tools/browser/intl/README.md) says which file does what, how the data are
made, and what is different from Chromium.

| File | Lines | What it is |
| ---- | ----- | ---------- |
| `parse.omg` | 2,420 | From the text of a script to a tree. |
| `compile.omg` | 2,890 | From the tree to code for the stack machine. |
| `core.omg` | 6,820 | Values, objects, the loop that runs the code, the collector. |
| `lib_base.omg` | 1,830 | `Object`, `Function`, `Symbol`, the errors, `JSON`, `Reflect`, `Proxy`. |
| `lib_array.omg`, `lib_string.omg` | 2,980 | `Array`; `String`, `Number`, `Math`. |
| `big.omg`, `lib_big.omg` | 1,250 | Whole numbers of any length: the sums, and `BigInt` with its methods. |
| `pattern.omg` | 1,020 | Reading a regular expression, and what is wrong with it. |
| `matcher.omg` | 1,110 | The program for one, and the machine that runs it. |
| `lib_regexp.omg` | 790 | `RegExp`, and what `match`, `replace` and `split` do with one. |
| `lib_intl.omg` | 770 | `Intl`: `NumberFormat`, `PluralRules`, `ListFormat`, `RelativeTimeFormat`, `DisplayNames`. What languages do is in [`../intl/`](../tools/browser/intl/README.md). |
| `lib_locale.omg`, `lib_collate.omg`, `lib_segment.omg`, `lib_duration.omg` | 850 | `Intl.Locale`; `Intl.Collator` and `localeCompare()`; `Intl.Segmenter`; `Intl.DurationFormat`. |
| `lib_local.omg` | 100 | `toLocaleString()` of numbers and lists. |
| `lib_coll.omg`, `lib_typed.omg` | 1,970 | `Map`, `Set` and the weak ones, `Date`; `ArrayBuffer`, typed arrays, `DataView`, `TextEncoder`. |
| `lib_iter.omg` | 320 | What every iterator can do: `map`, `filter`, `take` and so on. |
| `lib_new.omg` | 560 | What came since 2023, such as `toSorted()`, `Object.groupBy()` and sets that are compared, and what is there for old pages. |
| `lib_promise.omg` | 870 | Promises, `async`, timers and the queue of small tasks. |
| `lib_module.omg` | 550 | Modules: which name of one is which variable of another, and the order in which they run. |
| `engine.omg`, `run.omg` | 300 | The engine as one module to import; the command-line program. |

### The page, for scripts

`dom.omg` is the document as scripts know it: `document`, `window`,
elements with their properties and methods, events, timers, `fetch`
and `XMLHttpRequest`, `localStorage`, `history`, `location`,
`getComputedStyle` (whose answers `computed.omg` writes) and the sizes
of boxes. The elements are the same
tree the parser made and the layout reads; a script holds an element
through a small object that names it by number, made the first time
it is asked for. An element with an `id` is also a global of that
name, as old pages expect.

The properties of an element are not its own: they are accessors on the
prototypes of their interfaces, as the standards say, since programs like
React and Svelte take them from there, or look there for what a browser
can do. `faces.omg` holds a table of them, and what is not in it is not
claimed: `"onplay" in element` is false. Reading `element.title` does not
go through the accessor as long as no script has put another one in its
place. `node.childNodes`, `form.elements`, `getElementsByTagName()` and
the like give lists that are alive. Such a list looks for its nodes when it
is asked something and the page has changed since the last time. Where an
element stands among its sisters and which ones have an `id` is
remembered, so that going through 20,000 elements, or adding them, takes
less than half a second.

A script can define elements of its own (`customElements.define("my-menu",
class extends HTMLElement { ... })`), also ones that stand for a known
element (`<p is="my-text">`). `customs.omg` keeps what was defined, and
makes such an element where its name is met: in `createElement`, in the
parser, which stops at it so that the constructor runs before the element
has attributes or children, and in the page as it is when the name is
defined. What an element is told (`connectedCallback`, `attributeChangedCallback`
and the others) waits in a line and is told when the call that changed the
page is done, before the script goes on. The native functions that can change
a page get such a line only when a page defines its first element, so that
other pages pay nothing. An element whose constructor throws stays an
`HTMLUnknownElement`, and the page's `onerror` hears of it.

A class that says `static formAssociated = true` makes fields of forms
(`internals.omg`). `node.field` holds what such an element sends and what is
wrong with it, as it said through its `ElementInternals`, and `forms.omg`
reads that wherever it goes through the fields of a form: for `FormData`,
for sending, for `:invalid` and for `form.elements`. After each change of
the tree the fields that were moved are asked again which form they are in and
whether they are out of use, and so are those that name their form
(`form="..."`), wherever they stand.

An element can have a second tree of its own, its shadow tree
(`element.attachShadow()`, or `<template shadowrootmode="open">` in the
HTML). It is shown where the children of the element, the host, would be, and
a `<slot>` in it shows those of the children that are meant for it. So there are
two trees: the one that scripts change and the parser builds, and the one
that is shown. `flat.omg` knows the second: whoever looks at a page as it is
seen (styles, boxes, the mouse, `innerText`, sizes for scripts) asks it for the
children of a node (`flat.kids_of()`) and for what is around it, and never
reads `node.kids` for that. Which slot shows what is worked out again when
somebody asks after a change, and `shadows.omg` tells the slots of it
(`slotchange`).

What is in a shadow tree is out of sight from outside. `querySelector()` and
`getElementById()` do not find it. An event that comes out of it changes its
target to the host on the way, and one that is not `composed` stays inside
(`happen.omg` works out the whole way before the first listener hears).
Style sheets of the page do not reach into it, and its own reach only the host
(`:host`, `:host()`, `:host-context()`) and what its slots show
(`::slotted()`), besides the parts it names for others (`part`,
`exportparts`, `::part()`). In `css.omg` each tree has its sheets in a book of
its own, and declarations are sorted first by the tree they come from, then by
layer and weight. Sheets that a script made (`adoptedStyleSheets`) can be shared
among trees. A page without shadow trees pays hardly anything for this: `node.shadow`
and `slot.given` are there only when there is something in them.

Every change of the tree goes through a few procs in `dom.omg`
(`settle()` puts nodes somewhere, `take_out()` and `empty()` take them
away, `set_words()` changes a text), whoever asks for it: a method of a
node, `innerHTML`, or the parser. They tell those who have to know:
`watch.omg`, which writes a record for each `MutationObserver` that
watches this place, and `walk.omg`, whose iterators stand beside a node
that may go away. Before a script's change is made, `children.omg` looks
at whether it can be: a node cannot go into itself, a document has one
element. The errors have the words that Chromium gives them, since
programs show them to people. An observer hears of its records when the
running script has ended, as a promise does, and while the page is still
being read, after each piece of it.

`innerText` (`inner.omg`) is the text as a reader sees it: without what is
hidden, with one space where a line shows one, a new line for each block and
row of a table, a tab between cells, and the capitals that `text-transform`
makes. It needs the styles, but no layout, and what was found out about a
block is kept until the page changes, so that a script can ask a thousand
links one after another.

Sixty times a second at most, and only when somebody asks for it, the
page has a turn for the next picture (`frames.omg`): [what moves](#what-moves)
goes on and its events are told, the functions given
to `requestAnimationFrame()` run, then each `ResizeObserver` hears which
of its elements have another size, then each `IntersectionObserver` which
of its elements have come into view or left it. For that the page is laid
out, so the observers look again only when it has changed or something has
scrolled, and on a page whose layout takes long they rest four times as
long as that took. What is in view is what the window shows of an element
after the boxes around it have cut it off (`overflow`); `clip-path` is not
taken into account, and `isVisible` is always false.

**Style sheets.** A script can read and change all of them: `element.style`,
`document.styleSheets`, the rules in them with their selectors, conditions
and declarations, `insertRule()`, `new CSSStyleSheet()` and
`document.adoptedStyleSheets`. The sheets are read a second time for that
(`rules.omg`), and only when a script asks, because the cascade throws away
what a script wants to see: the order, short properties, what was written. A
change writes the text of the sheet anew, and the cascade reads that. The
texts are those of Chromium, down to spaces and to which short property is
put together from its parts. A sheet from another site cannot be read
unless that site allows it. `el.style` shows only properties that this
browser knows, so a script that looks for `"columnCount" in el.style`
learns the truth.

What a page sends (`posts.omg`) is copied at that moment, with
everything in it, so nobody sees later changes: this is what
`structuredClone()` does too. A port of a `MessageChannel` holds what came
until it is started, and can be sent through another port itself, as the
bytes of an `ArrayBuffer` can; whoever sent them then has none. All of it
stays within one page: a `BroadcastChannel` does not reach other windows.

What a script asks a server for is a `Request`, and what it gets a
`Response` (`fetches.omg`). Their bodies are streams (`streams.omg`), made
when a script asks for one: until then the bytes are simply kept. An answer
comes whole, because the browser waits for it, so the stream of one gives
its parts without a pause; a stream that a script sends is read to its end
first. What is thrown away before the answer is there (`AbortSignal`) is not
asked for. `XMLHttpRequest` (`xhr.omg`) tells its listeners the same things
in the same order as other browsers, but all of them when the answer is there,
and that is also when it looks at its `timeout`.

`crypto.subtle` (`subtle.omg`) is there on pages that came over HTTPS, from
a file or from this computer, as the standard wants, and has all of the
standard's algorithms but the newest: hashes, HMAC, AES, PBKDF2, HKDF, ECDSA,
ECDH and RSA, with keys as raw bytes, as JSON, as SPKI and PKCS #8. A key
that a script marks as not to be exported stays inside; its bytes are not
within reach of the page. The page waits while such a method works: a new RSA
key of 2048 bits takes a second, 600,000 rounds of PBKDF2 two.

`happen.omg` holds a table of the 30 kinds of events: what each carries,
what it is called there and what a script may give when it makes one. An event
of the browser itself is made from the same table and says `isTrusted`; one that
a script made never does. `around.omg` is what stands around the document:
`navigator`, `screen`, `performance`, `matchMedia()`, `visualViewport` and so
on. What they say about the person's computer is little and the same for
everybody: the language is always "en-US", there are no plugins, and every
permission that a page asks about is refused.

The parser stops at each script and runs it, and what follows is read when
it has ended (or has written more text with `document.write`). It does not wait
for style sheets, but a script that comes after one does, since it may ask how
something looks. When the
whole document has been parsed, with `document.readyState` at "interactive",
come modules and scripts with `defer`, in the order of the document, and then `DOMContentLoaded`.
Scripts with `async`, and those that a script has added, run as soon as they are here, whatever else goes on.
`load` is sent when all scripts, style sheets, pictures and frames have come (or after two
minutes, and after 30 seconds when only scripts that add more scripts go on). An
inline handler (`onclick="..."`) is compiled when it is first needed;
the names in it are those of the element first, then of its form, then
of the document.

`loader.omg` fetches modules (`<script type="module">` and what those
import) and keeps the import maps, which say what a name like "vue" stands
for. All of a module's imports are fetched, those of one level at once, before the
first line of any of them runs. Modules of other sites need the permission of
that site (`Access-Control-Allow-Origin`), as the standard wants, and
the page's own rules are asked about each. JSON can be imported with
`with { type: "json" }`; style sheets cannot.

What a script throws and nobody catches goes to `window.onerror` and the
`error` event, with the text and line where the error was made, and
broken promises to `unhandledrejection`. Of a script from another site
that did not say who may read it the page hears only "Script error."
`<link>` and `<style>` tell when their style sheet has come (`load`) or
has not (`error`), and so do `<link rel="preload">` and `"modulepreload"`.
What these have fetched is used when somebody asks for it in the same way.

What has come from the network is told in the order in which it came, and before the
timers that are due. A script that sends itself one message after the other, as React does
for its turns, does not hold it up.

Events from the window (a click, a key, the pointer moving, a field
changing, the wheel, the page or a box scrolling) are sent through the tree the way the
standard says, capture and bubble, and a handler that calls
`preventDefault()` stops what the browser would have done: the link
is not followed, the form is not sent, the letter is not typed.

What a click does is decided in `dispatch()` in `dom.omg`, for clicks of
the user and of scripts alike: the nearest link, button, box or label around
the place acts, after everybody has heard of the click. A box is ticked
before that, and unticked again when somebody says no. For links and buttons
`dom.omg` asks the browser to act (`activate`).

For each thing the mouse does, scripts hear of a pointer event and then of the
older mouse event (`mouse.omg`); if they say no to `pointerdown`, the second
kind stays away until the button is let go. `setPointerCapture()` gives
everything to one element until then. There are no events for touches, and
none when the mouse leaves the window.

What has the keyboard loses it when it is taken out of the page, hidden or
switched off.

A form that is to be sent goes through `send()` in `page.omg`: is
anything wrong (`invalid`), do the scripts agree (`submit`), what does it
send (`formdata`), and where to. `forms.omg` knows the fields without the
help of `dom.omg`, since forms work on pages without scripts too.

What the user has selected is there as `getSelection()`, with ranges
(`document.createRange()`) that stay where they were while the document
changes, and in a field as `selectionStart` and `selectionEnd`; scripts can
select, and hear of it (`selectstart`, `selectionchange`, `select`). Of
what is typed and pasted they hear before (`beforeinput`, `copy`, `cut`,
`paste`), and can do something else instead. There is no
`contenteditable`.

Requests of scripts go on beside the page: `fetch()` with its answers as streams,
`XMLHttpRequest` with its progress and `timeout`, and `EventSource` (`eventsource.omg`),
which connects again by itself and says what it has heard last. `AbortController` ends the first
in the middle. Only an `XMLHttpRequest` that was opened to be waited for (`async` false) holds up the page. The page does
one thing at a time all the same: a script runs to its end before anything else is told,
and timers run between the window's events. When scripts have changed the page it is laid
out again before the next thing that needs the layout (drawing, a
click, a script asking for a size), not after every change: only the
styles of the changed elements and what is below them are worked out
again.

### Drawing on a `<canvas>`

`getContext("2d")` gives all that the HTML standard has for paths, boxes, lines
with caps, joins and dashes, clips, gradients (straight, round and around a
point), patterns, shadows, pictures, text, transforms, `globalAlpha`, all 26
values of `globalCompositeOperation`, single pixels (`ImageData`), `Path2D`,
`ImageBitmap` and `OffscreenCanvas`; `toDataURL()` and `toBlob()` write PNG,
whatever kind is asked for, as the standard allows. Missing are `filter`,
`fontStretch`, `fontVariantCaps`, `fontKerning`, `textRendering` and `lang`, which are not there at all, so
that a page which looks for them sees it. `getContext("webgl")` and the like
give `null`.

A canvas is a list of bytes in the page's process (`sheet.omg`). The page is not
laid out again when something is drawn on it, only painted. It has at most 32,767
pixels on a side and 67,108,864 in all (256 MB); a larger one draws nothing, and
`toDataURL()` says `data:,`, as in Chromium for its own limit.

A picture of another site may be drawn, but from then on the canvas
gives its pixels to nobody (`SecurityError`), and neither does what is made
from it: a pattern, an `ImageBitmap`, another canvas. What counts is
where the picture came from in the end and by which way, not only its address; one that
was fetched with `crossorigin`, and allowed, can be read. Pictures from files count as another
site's.

### Memory

Objects scripts no longer reach are freed by a collector at the end
of `core.omg`: mark and sweep over `H`. It runs only between two
pieces of work, when a script, a handler or a timer has returned,
because then nothing is in the middle of using an object; and only
when as many objects were made since the last time as that one left
alive (and at least a hundred thousand). Going through 350,000 live
objects takes about a tenth of a second. A page that made 20,000
objects in a timer, fifty times over, ended at 957 MB before there
was a collector and ends at 65 MB with it.

An element lives as long as it is in the document or a script holds
it or any element of its tree, and with it the listeners on it and
the properties scripts gave it. `WeakMap`, `WeakSet` and `WeakRef` are
weak. Nothing is freed while a script is still running, and a
closure keeps every variable of the function it was made in, not only
the ones it names.

### Scripts that do not end

A page can hold `while (true) { }`, by mistake or on purpose. The engine
counts turns of loops and calls, and every 5 to 50 milliseconds it asks the
browser whether to go on (`set_watch()` in `core.omg`). The browser then
looks at its window. What the user does in the meantime is kept until the
script ends. When one has been running for three seconds, the status line
says so, and Escape stops it. From then on no script of the page runs,
no `catch` and no `finally` either; F5 loads the page anew. Closing the
window works all the time. All that promises have to do after a script
counts as a part of it, and so does what the engine does by itself for
long, such as making a key from a password or multiplying a `BigInt` of a million digits.

Memory has limits as well. The scripts of a page may take half of what the
computer has, and never more than 4 GB; one that wants more is stopped the
same way. This is known on Linux and OMG OS only, from `/proc/self/statm`. A
string has at most 268,435,456 characters and an array 50,000,000 items on
every system, and a `BigInt` 67,108,864 bits. A script that wants more gets a `RangeError`.

Functions may call each other 6,000 deep. Where a method of the engine stands
between them (`forEach`, `sort`, a getter, `toJSON`), 1,500 are the most, or
750 where the method itself has to clean up after an error. Then comes a
`RangeError` that scripts can catch. An element of the page is at most 512
deep, as in Chromium: what would be deeper stands beside it.

### What has been run

Besides the tests, these were loaded unchanged and used, and gave
what they give in Chromium: jQuery 3.7, Lodash and Underscore, Preact,
Vue 3 (the build that compiles templates in the page), React 18 with
ReactDOM, Alpine and htmx. Of real sites, Hacker News, Wikipedia and
MDN run their scripts without an error that nothing catches; the
BBC's front page draws but one of its scripts gives up.

## How fast it is

Measured on 29 December 2026 on a machine with four processors, with a built `browser`, from
the start of the program to the screenshot being written, the middle of three runs:

| Page | HTML | Scripts | Total | With `--no-js` |
| ---- | ---- | ------- | ----- | -------------- |
| example.com | 0.6 KB | 2 KB | 0.2 s | 0.2 s |
| Hacker News, front page | 33 KB | 5 KB | 0.5 s | 0.5 s |
| Wikipedia, "Web browser" | 420 KB | 1.1 MB | 2.6 s, or 5.5 s | 1.0 s |

Wikipedia asks some readers for money and others not. The scripts for that want to know the size of something some 15 times, having
changed something each time, and each time all styles are worked out again (0.12 s),
because its style sheets use `:has()`. `--verbose` prints where the time goes.

What it brings to ask for many things [at once](#many-requests-at-once): a page with 50 pictures and 20 scripts from a
server that waits 50 ms before each answer, and ten real sites through the same proxy, before and after. For the sites
these are the better of two runs, with 1.5 s in which the page's scripts could go on.

| | One at a time | Now | Chromium |
| - | ------------- | --- | -------- |
| 50 pictures, 20 scripts, HTTP/1.1 | 3.83 s | 0.75 s | 0.69 s |
| the same over HTTPS with HTTP/2 | 3.78 s | 0.22 s | 0.16 s |
| Wikipedia, "Web browser" | 3.3 s | 2.5 s | |
| MDN, "flex" | 10.8 s | 6.1 s | |
| The Guardian | 15.6 s | 8.6 s | |
| nasa.gov | 11.2 s | 6.8 s | |
| bbc.com/news | 10.9 s | 4 to 8 s | |
| python.org | 4.4 s | 2.9 s | |
| debian.org | 1.9 s | 1.1 s | |
| gov.uk | 2.0 s | 1.7 s | |

example.com takes as long as before, and Hacker News 0.5 s instead of 0.7. What is left is work: scripts, styles and laying out.

The JavaScript engine alone, on small loops written for the purpose,
beside Node 22 on the same machine. Node compiles to machine code as
it runs; this engine is an interpreter in a language that is itself
young.

| | This engine | Node |
| - | ----------- | ---- |
| `fib(27)`, 630,000 calls | 0.26 s | 0.006 s |
| A loop of 3 million additions | 0.58 s | 0.005 s |
| Making 300,000 objects and reading them back | 0.36 s | 0.033 s |
| Joining 200,000 strings to one | 0.05 s | 0.030 s |
| Sorting 100,000 numbers with a function | 0.86 s | 0.038 s |
| 50,000 regular expression tests, `/(\w+)@(\w+)\.com/` on a short line | 0.15 s | 0.009 s |
| Making 500,000 closures | 0.35 s | 0.066 s |

That is 5 to 120 times slower than Node, which is enough for jQuery,
Vue and React to feel immediate on a page and not enough for a game.

| Step | Speed |
| ---- | ----- |
| SHA-256 | 46 MB a second |
| ChaCha20-Poly1305 | 70 MB a second |
| AES-GCM | 38 MB a second |
| X25519 | 3.5 ms |
| ECDSA check, P-256 / P-384 / P-521 | 7 ms / 16 ms / 36 ms |
| RSA check, 2048 to 4096 bits | 1 to 6 ms |
| A whole handshake's certificate checks | 10 to 90 ms |

A good chain is remembered, so the second connection to a site does
not check it again.

That a page has a process of its own costs a little at the start. The best and the middle of twelve runs
with `--screenshot`, before and after (29 December 2026):

| | One process | Two |
| - | ----------- | --- |
| `about:home` | 37, 42 ms; 46 MB | 51, 55 ms; 58 MB |
| A file with 6,000 paragraphs | 522, 552 ms; 161 MB | 513, 528 ms; 175 MB |

Scrolling in a window shows 60 pictures a second with either.

## How it is tested

`tests/browser.sh` (run by `tests/run.sh browser`) builds
`tests/browser/check.omg`, a program that exposes each part on the
command line, and asks 125 things of it, of the browser and of the
JavaScript engine. Nothing in it needs the network or a screen.

- **Ciphers and hashes**: 116 vectors in `tests/browser/vectors.txt`,
  from the RFCs and NIST where they give them, and otherwise worked
  out with Python's `cryptography` package: every hash, HMAC, HKDF,
  both ciphers (with tampered messages that must be refused), X25519,
  three curves, ECDSA and RSA checks that must pass and that must fail.
- **Mistakes others have made**: 7,352 questions of
  [Project Wycheproof](https://github.com/C2SP/wycheproof), run by
  `tests/browser/wycheproof.omg`: points off the curve, signatures
  written in ways that are nearly right, carries that are easily lost.
  They found no forged signature that was believed, and three ways of
  writing a good one that should have been refused and were not.
  Another file holds RSA signatures that are right by the sums, with
  keys too large, too small or with an exponent of 1.
- **Certificates**: 50 cases against a small authority made for the
  tests (`tests/browser/pki/`), with the clock fixed: a good chain,
  wildcards, an IP address, the wrong host, a root nobody vouched for,
  a certificate from the future and one that ran out, a chain with a
  link missing, a certificate with one bit changed, one signed by a
  certificate that may not sign, RSA-PSS, and a self-signed
  certificate off and on the list, seven authorities that all vouch
  for each other, and chains in which someone does what their
  certificate does not allow. `openssl verify` refuses those too, but
  for three in which this browser is stricter. Another 170 chains are
  made after the descriptions of a public collection of hard cases,
  x509-limbo. The browser accepts all 39 good ones and refuses 95 of the
  131 bad ones; `tests/browser/hard/README.md` says why it lets the
  others pass. Every authority on the
  built-in list has to have a key that the browser can use, and its own
  certificate has to be signed with it.
- **Revoked certificates**: 91 cases of lists and answers in
  `tests/browser/revoked.txt`, with the clock fixed: about the right
  certificate and about another, signed by the authority, by a helper it
  named, by somebody else with the same name, out of date, altered, cut
  short, with conditions. Then real connections to `openssl s_server`,
  which sends answers along, with lists served over HTTP: one that is
  missing, one that was moved, one that never ends, one that stops after
  its first byte.
  While this was written, its verdicts on 509 certificates from the
  public logs with the 313 lists they name were the same as those of
  Python's `cryptography` package.
- **Pages that lie**: `tests/browser/liar.omg` is this browser with something else in the place of the
  page's process. It says what a test has it say (`tests/browser/pages/js/lies/`): that it is another site,
  that the user has clicked, that it wants a file, a cookie or a window, and things that make no
  sense. The test looks at what it gets, which should be nothing, and whether the browser is still
  there. `noise.omg` makes such messages up. 24 million of them did no harm while this was written.
- **Pages in frames** (`frames.sh`): what two or three pages say to each other, when frames load, who may lead whom elsewhere,
  and what is refused, as in Chromium. A user at a window (`frames.script`) clicks, types, scrolls and presses Tab
  in pages that lie in one another. Pages that lie do it with frames too: they say that a click was for a frame that is elsewhere, take keys
  that they were not given, and spoil what they send to others.
- **Sites**: 191 rules about who owns a name and what a page may have
  (`tests/browser/rules.txt`), 151 series of visits that set cookies in
  odd ways (`cookies.txt`), 198 lists of sources from which a page may
  have pictures (`sources.txt`), and a page that asks its own site and two
  others for everything in some ninety ways (`pages/js/sites.html`). What
  its scripts get and what the servers hear are the same 226 lines as
  with Chromium. Another page goes back and loads itself again
  (`pages/js/back.js`), and one has rules of its own (`pages/js/csp.html`).
- **What it remembers**: 49 questions about servers that want HTTPS
  (`https.txt`), then runs of the browser one after the other and at the
  same time, one of them stopped by force, with a look at the files: who
  can read them, and that nothing of what was forgotten is left. A user
  made of text goes through the history in a window (`memory.script`). The
  store itself has a suite of its own, `tests/keep.sh`, with four programs
  that write at once and are stopped at random.
- **HTTP/2**: 359 conversations with servers, most of them doing something wrong (`h2.txt`), and 150 blocks of headers
  (`hpack.txt`), then a page that asks a server made of node's `http2` for everything in odd ways, twice
  (`h2-server.js`). While this was written, 2,500 random conversations were compared with nghttp2: 2,134 came to the
  same end. In the others this browser gives up one answer where nghttp2 gives up the connection, names another
  reason, or refuses a header that nghttp2 leaves out (as Chromium does). 19,000 blocks of headers were the
  same as with Go's library.
- **The order of things**: 30 pages made up at random from scripts of all kinds, style sheets, pictures, frames, timers and
  requests, whose server makes them wait (`order.html`): when each hears of what, as in Chromium. 320 such pages were the same
  while this was written. Others stop requests, read answers while they come, listen to a server (`listening.html`), or
  have style sheets that come late.
- **Windows, files and bookmarks**: users made of text open and close
  windows, save files and make bookmarks (`windows.script`,
  `saving.script`, `trouble.script`, `bookmarks.script`), while a server sends slowly, too
  little, or in odd ways (`pour.omg`). 245 names that servers might give a
  file are compared with what Chromium calls them, but where the browser
  is more careful (`files.txt`).
- **Addresses, HTML, unpacking**: files of cases with the wanted
  answers beside them in `tests/browser/want/`.
- **Pictures**: nine files covering the kinds of PNG, GIF and JPEG,
  each decoded and its pixels compared by checksum with what Pillow
  decodes. `tests/draw/` has many more, which use every way that the
  formats allow.
- **Layout**: a page laid out 800 and 400 pixels wide, the place and
  size of every box compared with a list.
- **Where lines end**: 1,826 texts from characters of every class
  (`breaks.txt`), and 1,142 pieces of HTML in several widths, as in Chromium.
- **Boxes that scroll**: 100 pages made up at random, scrolled by
  scripts, and 42 boxes compared as pictures, both with Chromium; and a
  user with a wheel, keys and the bars. While this was written another
  1,600 boxes and 56 users of 14 steps each were compared too. What is
  left are pixels at the edges of what is turned or enlarged.
- **HTML**: the 1,692 texts of html5lib-tests that need no scripts, and
  1,000 made up at random, become the trees that they become in Chromium
  (`trees/`). While the parser was written another 800,000 were compared;
  those that differed, one in 10,000, are of the kinds that the guide
  names under [HTML](#html).
- **Drawings**: a page with 78 boxes full of pictures, drawings,
  backgrounds and masks looks as in Chromium, but for how edges are
  softened (`shown/`). The drawing itself is tested by `tests/run.sh draw`.
- **The whole thing**: a page drawn with `--screenshot` and the
  checksum of the picture compared. The page holds no text, so the
  picture does not depend on which fonts a machine has. The Windows
  build, run under Wine, gives the same checksum. A second page holds
  text and is drawn with the fonts that come with OMG.
- **HTTP**: `tests/browser/server.omg`, a small server in OMG, answers
  with a length, in chunks, gzipped, with redirects (and a loop of
  them), cookies, and by closing; `check fetch` must get each right.
- **TLS**: `openssl s_server` is started with keys made on the spot,
  thirteen times: both versions, each cipher, ECDSA and RSA
  certificates, servers that insist on P-256, P-384 or P-521, and one that
  asks for a client certificate. A page is fetched through each.
  Servers that offer only TLS 1.1, only RSA key exchange, or a
  certificate nobody vouches for must be refused. Skipped where
  `openssl` is not installed.
- **The JavaScript engine**: twenty scripts in `tests/browser/js/`,
  run by `js/run.omg`. What each
  must print is what Node prints for the same file, byte for byte.
  One of them, `differences.js`, is the other way round: it holds
  what this engine knowingly does differently, with its own answers,
  so that a change in any of them is seen.
- **`BigInt`**: 2,560 sums at random as in Node (`js/bigint.js`) and 1,500 expressions
  that mix them with every other kind of value as in Chromium (`pages/js/bigint.html`).
  While it was written, 164,000 sums of up to 9,000 bits were compared with Node,
  and with Chromium 100,000 expressions, 15,000 calls of typed arrays, and what 153,000
  calls of every built-in function do with one.
- **Texts of styles**: 2,811 questions about how a declaration, a series of
  them, a selector or a rule is written after it has been read
  (`texts.txt`), and 300 style sheets made up at random with what is left of
  them, all as in Chromium. While this was written another 7,700 sheets were
  compared, 823 values with each of 297 properties, and 435 selectors.
- **Scripts in pages**: some sixty pages whose scripts read and change the
  tree, send events, fill in forms, set timers, ask for styles and
  sizes, and use `fetch`, `XMLHttpRequest` and cookies against the
  test server. They print what they find with `console.log`, and what
  they must print is what Chromium prints for the same page.
- **Scripts that want too much**: functions that call themselves through
  every part of the engine and values that are too large, as in Chromium
  (`pages/js/deep.html`); 21 scripts that never end, or not for minutes (`endless.txt`), each of
  which has to be stopped; and a user made of text that presses Escape and
  closes the window while one runs (`stuck.script`).
- **The collector**: every one of those scripts and pages is run a
  second time with `--collect-always`, which collects after every
  script and every timer, and must print the same. A script and a
  page made for it hold on to things in every way there is (closures,
  a stopped generator, a waiting `async` function, elements in no
  document, listeners) while timers make and drop thousands of others.

Beyond the suite, the browser was pointed at some fifteen real sites
while it was written (Wikipedia, Hacker News, the BBC, MDN, python.org,
gnu.org, DuckDuckGo and others), which is where most of the layout
fixes came from. Each gave a certificate chain that checked against
the built-in authorities. The rules for what a certificate may not do
and for how a signature is written were made stricter later. They were
tried on 6,143 chains picked at random from the public logs of
Certificate Transparency, each looked at as on the day after it was
issued: 6,120 were good, and the other 23 had been refused before too
(22 of them name no host). The rules that came with the hard cases
changed no answer on 4,117 other chains from those logs: 4,096 were
good. On 5,200 chains made at random, with limits
and mistakes of every kind, the verdict was compared with that of
`openssl verify`. The browser was the stricter one where a server's key
may not sign, where an issuer is limited to certain mail addresses, and
where a `*` covers a forbidden name. It was the laxer one only for
certificates made out "for any use", which it takes for servers, and
where one of two authorities of the same name has to be tried and
`openssl` stops at the first.

Addresses answer the public questions of
[web-platform-tests](https://github.com/web-platform-tests/wpt) and of
Unicode: 1,143 about addresses, 6,389 about names of servers in all
alphabets, 1,113 about types and `data:` addresses, none wrongly. The
normal forms of letters are right for all 20,000 lines of Unicode's own
test. Of 3,500 addresses made up at random, eight came out in another way
than in both Chromium and Node.js, each because these are more lenient
than the standard.

Regular expressions were compared with Chromium too: the characters of all
946 names that `\p{...}` takes, 282 patterns with something wrong, 211
questions about the methods, and 170,000 patterns made up at random, each
tried on texts made up at random. No difference was left but for the limits
above. The same holds for the capitals and small letters of every character,
and 8,000 random texts in Greek, Turkish and Lithuanian.

`Intl` was compared with Chromium in all of its languages. 48,966 characters come in the same
order in each of 88 ways to sort, 16,000 random texts and 52,000 lines of Thai, Chinese and the like are
cut at the same places but for one, and of 30,000 random numbers 49 end in another digit: they have 16
digits or more, and Chromium rounds them with floating-point numbers. In some languages, such as Kazakh
and Uzbek, Chromium has no words for units or lists and writes English; this browser has
them. The [whole list](../tools/browser/intl/README.md#compared-with-chromium) is with the files.

Shadow trees were compared on 600 pages made up at random, with trees in
trees, slots in slots, styles from inside and outside, and changes by a script
after which the page was measured, its text read and points on it asked for
(`tests/browser/pages/js/shadows-wild.html#7` shows page 7, `#1-100` a hundred
of them). In about one page of forty something differs. Mostly it is the size of
an inline element with nothing in it, where Chromium remembers that it once had
something. An event `slotchange` comes in another order than there when a slot is taken out and put
back into the same tree in one go: this browser does what the standard
says. `:focus-within` holds for an element that has the focus but stands in no slot, and
a rule with `:has()` about the host follows when the children of the host
change.

The rules between sites were compared with Chromium in the same way:
pages made up at random asked servers of six origins, over HTTP and
HTTPS, with odd headers, redirects and answers. Of the last 2,560
requests the servers heard the same, and the scripts got the same, but
for about twenty; in those the browser keeps to the letter of the
standard where Chromium does not, or Chromium asked twice. 1,960 series
of visits with cookies, 20,000 addresses with odd hosts and 61,105 names
of sites were compared too, the names with another program that reads
the same list. The rules that a page brings itself were compared on 700
made-up pages, each with rules made up as well, and on 3,500 lists of
sources: no difference was left. Of 136 pages with forms, `sandbox` and
`upgrade-insecure-requests` 15 differ. This browser also asks over HTTPS
where a server sends it on, says so to the script that asked, and runs no
scripts where it cannot keep them shut in. What was done with scripts beyond the
suite is under [What has been run](#what-has-been-run).

What scripts draw on a `<canvas>` is compared with Chromium in three ways: what
the objects say and which mistakes they name (seven pages), 70 paths at 17,500 points, and
drawings made up at random, pixel by pixel (`tests/browser/sketches.js`). A
pixel counts as different when one of its parts is off by more than 40 of 255. Of 275 such
drawings of eleven kinds 0.2% of the pixels were; most of these are at the edges of lines
thinner than a pixel (1.3%) and of letters (0.4%). The suite has 132 drawings with
Chromium's answer beside them.

## What is not there

- **In JavaScript**: no `Intl.DateTimeFormat`, no resizable or shared
  `ArrayBuffer`, no `Atomics`. `toLocaleString()` of a date takes no notice of the language. An array has no holes, a string counts characters and not UTF-16
  units (so `.` in a regular expression without the flag `u` is a whole emoji),
  and dates are in UTC. A proxy of a function traps calls and
  `new` only. `eval` runs its text at the top level and does not see
  the variables of the function that calls it. An error is known by its line, not by its column.
  Setting `arguments[0]` does not change the parameter. Many programs that
  the standard calls wrong are run all the same.
- **For scripts in a page**: on a `<canvas>` no WebGL and no filters; no WebSocket, workers, service
  workers or IndexedDB. `crypto.subtle` has no Ed25519 and no X25519, and
  no AES keys of 192 bits (as Chromium). There is one registry of elements that
  scripts define, not one for a part of the page; `formStateRestoreCallback` is never called, and the
  properties that name other elements for a screen reader
  (`ariaLabelledByElements` and its like) are missing. There are
  no documents of XML: `DOMParser` reads them as HTML. There is no
  `rejectionhandled` event. There are no `storage` events: a page finds
  what another window has put into `localStorage`, but is not told. Windows cannot
  reach each other (`opener`).
- **In frames**: a script cannot reach into the document of a frame, not even of its own site or an empty one
  (`contentDocument` is `null`, `frameElement` too); sites that write into an empty frame go without. "Back" does not undo what was
  followed inside of a frame. Ctrl+F, the list of headings and the caret of F7 are for the page around only.
  A frame that is turned shows upright, one that is enlarged is less sharp, and `filter` does not change it.
- **AVIF pictures.** Animated GIFs and WebPs stand still. `sizes="auto"` counts
  as not said, and the posters of videos are not shown. No video or
  sound.
- **In SVG**: no text, no HTML inside of a drawing (`foreignObject`), no
  `<animate>`; an `<svg>` with `overflow: visible` ends at its box all the
  same. What a mouse points at in a drawing is the whole drawing.
  Scripts can change a drawing by its attributes, not through `baseVal`.
- **HTTP/3**, and in HTTP/2 what few use: the server cannot send what nobody has asked for (push, which
  other browsers have dropped too), it is not told which request matters
  more (they are sent in that order instead), and one connection is not used for two names that a certificate has.
  `Link:` headers are not looked at (`preload`, `preconnect`), nor what a server says before
  its answer (`103 Early Hints`). `<link rel="dns-prefetch">` does nothing.
- **In TLS**: no way to find out that a certificate was revoked when its
  authority's lists cannot be reached or it has none; no certificate
  policies, no session resumption, no client certificates, and arithmetic whose time
  [depends on its secrets](#what-takes-a-time-that-depends-on-secrets).
- **Of what moves**: animations go by the clock only, not by scrolling (`scroll()`,
  `view()`, `animation-range`); a transition to or from `auto`
  (`interpolate-size`) and `overlay` are not there; two pictures as backgrounds change in the middle and do not fade into one another.
  `offset-path` moves nothing.
- **In CSS**: no `@container` and `@scope`; no `word-spacing`, `tab-size`, `caret-color`, `zoom`, colour or
  style of a line under text; not the units `lh`, `cap` and `cqw` and their
  relatives; no perspective; what is scaled up is enlarged as a
  picture, letters too; no `border-image`; a background with `fixed` moves with its box; no
  `subgrid`, no text in columns (`column-count`), no vertical writing;
  `scroll-behavior`, `scroll-snap-type` and `scroll-margin` change
  nothing, scripts cannot scroll a text area or the lines of a menu, and
  how far a box was scrolled is forgotten when you leave a page.
- **In HTML**: no `<object>` and `<embed>`.
- **In the window**: no tabs, no menu for the right button. What is
  copied is text without its look, and what is selected cannot be pulled
  elsewhere with the mouse. Pages and pictures are not cached on disk.
- **On Windows** a page is not locked in. The build is tested without a window (files, HTTP,
  and the screenshot checksum, under Wine), and a window was driven under Wine with clicks and keys.
  Nobody has written down how it does on a real Windows.
- **On macOS** a page is locked in by the rules of the system, which is tested without a window only.
