# Fixtures of the browser's tests

`tests/browser.sh` runs these. `check.omg` asks one part of the
browser one question and prints the answer; `server.omg` is a web
server that answers awkwardly on purpose.

Where the expected answers come from:

| File | What it is | Made with |
|------|------------|-----------|
| `vectors.txt` | 116 questions with answers: SHA-1, SHA-2, HMAC, HKDF, ChaCha20-Poly1305, AES-GCM, X25519, ECDH and ECDSA on P-256, P-384 and P-521, RSA signatures (PKCS #1 v1.5 and PSS) | Python's `hashlib` and the `cryptography` package; the first two X25519 lines are the examples of RFC 7748 |
| `wycheproof/*.txt` | 6,320 questions with answers for the same algorithms, made to catch known mistakes | [Project Wycheproof](https://github.com/C2SP/wycheproof), Apache License 2.0 (`wycheproof/LICENSE`), as packed in version 0.7.0 of the Rust crate `wycheproof` (its vectors are of 10 September 2026). `wycheproof.omg pack` turned each `.json` file into one question to a line and left out the explanations, and what TLS has no use for: AES keys of 192 bits, nonces that are not 12 bytes, PSS salts not as long as the hash |
| `rsa-edges.txt` | RSA signatures at the edges of what is accepted: the largest key, the longest exponent, and seven that are right by the sums and must be refused | Python: a modulus made of many 256-bit primes, and `pow` |
| `pki/chain-maze.pem` | a server certificate and seven authorities with one name and one key, so that each vouches for all the others | `openssl req -x509` seven times with the same key and another serial number |
| `pki/trust.pem`, `trust-device.pem` | a second list of authorities: a root, a root that may issue only server certificates (`pathlen:0`), and a device's self-signed certificate, which is no authority; the last also by itself | `openssl req -x509`, P-256, valid for a hundred years from December 2026 |
| `pki/chain-by-device.pem`, `chain-past-limit.pem`, `chain-named.pem`, `chain-mail.pem`, `chain-odd.pem`, `chain-brief.pem` | chains under those for `bank.test`: signed by the device; one authority too many; an issuer with a critical limit to `corp.test`; an issuer for mail only; a critical extension that means nothing; an issuer that ran out in January 2027 | `openssl x509 -req -extfile` |
| `chains.txt`, `want/chains.txt` | 27 more chains, one to a line: old roots, an authority's certificate for its own next key, limits to names and addresses kept, broken and badly written, keys that may not sign | `openssl x509 -req -extfile`, and for the extension written twice a few lines of Python around `openssl dgst -sign`; the answers were compared with `openssl verify`, which lets three pass that are refused here: a `*` that covers a forbidden name, a server key that may only encipher, and 400 names under 300 limits |
| `names.txt` | names of organisations written in each kind of text a certificate may use, and whether one is inside the other | a few lines of Python |
| `hard/chains.txt`, `want/hard.txt` | 170 chains made to be judged wrongly | `hard/make.py`, after the descriptions of [x509-limbo](https://x509-limbo.com/testcases/), with Python's `cryptography` for keys and signatures; `hard/README.md` says how they were checked and where the browser's answer differs |
| `pki/root-p521.pem`, `chain-p521.pem` | a root and an issuer with P-521 keys, and under them a server certificate for `curve.test` | `openssl req -x509` and `openssl x509 -req -extfile`, valid for a hundred years from December 2026; `openssl verify` accepts the chain |
| `revoked.txt`, `want/revoked.txt` | certificates, lists of revoked ones (CRLs) and answers about them (OCSP), one to a line, and 91 cases made of them: right ones, and ones that are forged, altered, cut short, out of date, about something else, signed by somebody who may not, or with a condition nobody knows | Python's `cryptography` package, P-256 and one RSA key, for a clock that stands at 15 January 2027. The verdicts were written down by hand from RFC 5280 and RFC 6960 before the code ran, and compared with those of `openssl verify -crl_check -extended_crl` and, but for the dates, `openssl ocsp`. Openssl believes five lists that are of no use here: one for only some reasons to revoke, one that also speaks for other authorities, one with a byte behind it, one that names two ways it was signed, and one signed with SHA-1; it also passes over a critical condition in an entry |
| `authority.sh` | makes an authority with `openssl` when the suite runs, for the real connections: its lists and answers must be good on the day | |
| `pki/*.pem` | the others: certificates only, no keys: a root (RSA 2048), an issuer under it (P-384, may sign servers only), server certificates under that (P-256), one signed by the root with RSA-PSS, one that ran out after a day, one signed by a certificate that may not sign, one with a bit flipped, one self-signed | `openssl req` and `openssl x509`, valid for a hundred years from November 2026 |
| `pages/*.png`, `*.gif` | 44x30 pictures: colour, colour with alpha, 16 colours, grey; a plain GIF and an interlaced one with a transparent colour | Pillow; the checksums in `browser.sh` are of Pillow's own pixels (with transparent pixels black) |
| `pages/*.jpg` | baseline 4:2:0, progressive 4:4:4, grey | Pillow; the checksums in `tests/browser.sh` are those of its pixels |
| `pages/twenty.gz` | `dom.html` twenty times over, gzip -9 | Python's `gzip` |
| `pages/dom.html`, `want/dom.txt` | awkward HTML and the tree it should become | by hand, the tree read through once |
| `pages/boxes.html`, `want/boxes.txt` | boxes without text, and where each must be | by hand: every line of `boxes.txt` was worked out from the CSS rules before it was kept |
| `pages/paint.html` | borders, a gradient, round corners, a see-through disc, pictures | looked at beside Chromium; its checksum is the same from the Linux and the Windows build |
| `pages/text.html` | text in the browser's twelve usual faces, drawn with `OMG_FONTS=tools/draw/fonts` | its checksum is the one that the browser gave before its fonts moved to `tools/draw/`, on a Linux with the same Liberation fonts |
| `urls.txt`, `want/urls.txt` | addresses to take apart and links to resolve | by hand; the ones with odd hosts and ports give what `new URL` gives in Chromium |
| `rules.txt` | 191 rules: who owns a name, what a server hears about the page that sent the browser, what a page may ask for, which names in certificates stand for many | the first are the tests of the [Public Suffix List](https://publicsuffix.org) (`test_psl.txt`, in the public domain); the referrers are what Chromium sent; the rest by hand from the standards |
| `sources.txt` | 198 questions: may a page have a picture from an address, when its `Content-Security-Policy` names these sources | made up at random (and a few from the disk), and answered by Chromium |
| `cookies.txt` | 151 series of visits, forms and scripts that set cookies in odd ways, and what was sent and kept | made up at random, and answered by Chromium through Playwright, which had two servers on this machine for all the names. Left out were a few where the two differ: `Expires=1 Jan 2037 1:1:1x` is a date by the standard and none in Chromium, and `Max-Age=+5` the other way round |
| `https.txt` | 49 questions: may this server still be asked without HTTPS, after what others have said | by hand from RFC 6797, and the odd headers that browsers have met |
| `js/*.js`, `js/want/*.txt` | scripts for the JavaScript engine alone (`tools/browser/js/run.omg`), each printing lines | `TZ=UTC node script.js` with Node 22: the engine must print the same, byte for byte |
| `js/char-zero.js` | strings with the character of code 0 in them | Node, as the others. Not run where `omg --build` goes through C (macOS): a string of the C runtime ends at its first NUL, see `docs/06-runtime.md` |
| `js/differences.js` | what the engine does differently from Node, on purpose or not yet (no holes in arrays, no BigInt, strings counted in characters and not in UTF-16 units, ...) | by hand; its answers are the engine's own, so that a change in any of them is noticed |
| `pages/js/dom.html`, `events.html`, `want/js-*.txt` | pages whose scripts read and change the tree, send events, fill in forms, set timers, ask for styles and sizes, and print what they find with `console.log` | Chromium (through Playwright) opened the same file; the lines are its console |
| `pages/js/faces.html`, `want/js-faces.txt` | 730 properties of 96 interfaces: where each stands, what it says of a new element, what becomes of 17 values that are written into it, and what it makes of 40 values of its attribute; a number stands for all answers about one property | Chromium, as for `dom.html`. Set `all` in the page to the name of an interface to see the answers |
| `pages/js/lists.html`, `want/js-lists.txt` | lists of nodes: which follow the page, what is found by number and by name, options of a menu | Chromium, as for `dom.html` |
| `pages/js/tables.html`, `want/js-tables.txt` | `insertRow()`, `deleteCell()`, `table.tHead = ...` and the like, on 300 tables made up at random | Chromium, as for `dom.html` |
| `pages/js/valid.html`, `want/js-valid.txt` | what is wrong with 700 fields made up at random: `required`, `pattern`, `min`, `step`, dates, and the words for it | Chromium, as for `dom.html`, without its warnings about patterns |
| `pages/js/forms.html`, `want/js-forms.txt` | what forms hold for scripts: FormData, `submit`, `reset`, labels and boxes that are clicked, File and FileReader | Chromium, as for `dom.html` |
| `pages/js/sent.html`, `want/js-sent.txt` | what 19 forms send to a server, byte for byte: the test server gives the page back with what it was asked | Chromium with this server as its proxy |
| `pages/js/menus.html`, `want/js-menus.txt` | which option of a menu is chosen when scripts set, add, remove and copy options, `select.options` as a list that can be written to, what a form sends | Chromium, as for `dom.html` |
| `pages/js/pieces.html`, `want/js-pieces.txt` | `innerHTML` of tables, templates and menus, which take some elements and drop others; values of sliders with odd limits and steps | Chromium, as for `dom.html`. Left out is what needs the standard's way to read tables |
| `pages/js/over.html`, `want/js-over.txt` | which element is on top at 4,600 places: `z-index`, boxes that cut off, turned ones, `clip-path`, `pointer-events` | Chromium, as for `dom.html` |
| `pages/js/noscript.html`, `want/js-noscript.txt` | what scripts find in `<noscript>` | Chromium, as for `dom.html` |
| `pages/js/drawing.html`, `want/js-drawing.txt` | what scripts can ask of an `<svg>` and what is in it: boxes, lengths, classes | Chromium, as for `dom.html` |
| `trees/html5lib.txt`, `trees/random.txt` | 1,692 and 1,000 pieces of HTML, most of them in disorder, and under each the tree it becomes | the texts of [html5lib-tests](https://github.com/html5lib/html5lib-tests) (MIT, see `trees/LICENSE`), and texts made up at random; the trees are Chromium's (`trees/trees.js`) |
| `written.txt` | 290 small pages with lists, counters, quotation marks and `::marker`, among them every style of numbers, and under each its text with what the style sheet wrote | 160 by hand, 130 made up at random, all read by Chromium (`written.js`). Left out are those where the two differ on purpose: an item with `value=5` is number 5 for `counter(list-item)` too, as the standard has it, and the items of `<ol reversed>` count down to 1 there; numbers of 10,000 and more in Chinese, Korean and Armenian are written in digits |
| `whole.txt` | 390 whole pages, most of them without a doctype, and under each the box of every element: margins and heights of `<html>` and `<body>`, the older rules for lines, lists, tables and pictures, and which rules each of 29 doctypes stands for | 280 by hand, 110 made up at random, all measured by Chromium (`whole.js`). They hold no letters that can be seen, so that they do not depend on a font. Left out are those that ask how damaged HTML is read |
| `shown/` | a page with 78 boxes: pictures, drawings, backgrounds, masks, round corners, menus, things that are cut off or see-through | 60 were made up at random and chosen because each has something the others do not, 18 written by hand; `chromium.png` is how Chromium shows them (`shown/chromium.js`). Edges are softened differently, so the parts of the picture may differ a little |
| `shown/moved.html` | 24 boxes that are moved, turned, scaled and slanted, some of them in newer colours | 12 by hand, 12 chosen from 1,200 made up at random; `moved.png` is from Chromium |
| `shown/behind.html` | 72 boxes with backgrounds of several layers, gradients, shadows, every kind of border and outline, masks, filters and glass | 24 by hand, 48 chosen from 3,000 made up at random, so that nothing is left out; `behind.png` is from Chromium |
| `shown/large.html` | 21 boxes, shadows and pictures of up to 100,000 pixels, of which a corner is seen, and declarations that make no sense | by hand; `large.png` is from Chromium |
| `shown/rolled.html` | 42 boxes that scroll in boxes that scroll, with what sticks in them, is fixed or placed, after a script has scrolled them | chosen from 1,680 made up at random; `rolled.png` is from Chromium |
| `absurd.txt` | 29 pieces of HTML with sizes, angles and colours like `1e30`, each of which once ended the browser or kept it busy for ever | most were made up at random and then cut down to what was needed |
| `pages/js/computed.html`, `want/js-computed.txt` | what `getComputedStyle()` says about ten elements, 77 properties each, and where a shape is in an `<svg>` with a frame that has been moved | Chromium, as for `dom.html`. Left out is where the two differ: names of fonts, `text-align: start`, places that are `auto`, transitions (there are none here) |
| `pages/js/places.html`, `want/js-places.txt` | where floats go that stand in the middle of a line, what `<br clear>` does, how much room margins take that are `auto`, how large letters are in 40 nests of elements with and without the font of programs | Chromium, as for `dom.html`; the 40 were made up at random |
| `pages/js/layout.html`, `want/js-layout.txt` | where boxes go on 829 small pages: blocks, floats, lines, flex, grid, tables, boxes of a fixed shape, pictures, controls | half by hand, half made up at random; the answers are Chromium's (a window of 900 by 700). `NODE_PATH=$(npm root -g) node layouts.js BROWSER [SEED] [COUNT] [KINDS]` makes up more, asks both, and cuts what differs down to a few boxes |
| `pages/js/lines.html`, `want/js-lines.txt` | where the lines of 426 small blocks end, and how wide the blocks come out: words, spaces, links with padding, empty elements, boxes in lines, floats that a line meets on its way | half by hand, half made up at random; Chromium, as for `dom.html`, in Liberation Mono. Left out are those where a letter being 6.0009 pixels wide there and 6 here makes the difference |
| `pages/js/rolls.html`, `want/js-rolls.txt` | 100 small pages with boxes that scroll, stick and stay: how much there is to scroll, where everything is after three rounds of scrolling, what is found at 357 places, and what `scrollIntoView()` does | made up at random; Chromium with a window of 500 by 400. `NODE_PATH=$(npm root -g) node rolls.js BROWSER [SEED] [COUNT] [fixed,sticky]` makes up more, asks both, and cuts what differs down |
| `pages/js/reach.html`, `want/js-reach.txt` | what scripts may say to scroll a box, what a focus and the name after the `#` of an address scroll, and when the page hears of it | Chromium, as for `dom.html`, with a window of 900 by 700 |
| `pages/js/moved.html`, `want/js-moved.txt` | what scripts are told about boxes that have been moved: where they are seen, how large they were laid out, what is at a point | Chromium, as for `dom.html` |
| `pages/js/rules.html`, `want/js-rules.txt` | newer rules of style sheets when a script changes the page or asks | Chromium, as for `dom.html` |
| `values.txt` | 352 values of properties, sums and colours, and what they come to | 39 by hand, the others made up at random; the answers are Chromium's (`values.js`). Left out were mixes with colours that no screen can show, and with `none`, see the guide |
| `sheets.txt` | 92 small style sheets, and which rule wins for each element: selectors, rules inside of rules, layers, declared variables | 32 by hand, 60 made up at random; the answers are Chromium's (`sheets.js`) |
| `pages/js/states.html`, `want/js-states.txt` | what `:valid`, `:default`, `:disabled`, `:placeholder-shown` and twelve more say of every element of 80 forms, with what the user or a script has changed in them | made up at random; Chromium, as for `dom.html`. Left out is what the two see in different ways, see the page |
| `pages/js/turns.html`, `want/js-turns.txt` | which scripts run and when (empty at first, of an unknown kind, copied, moved, in text that a page inserts), and where `document.write()` in the head puts things | Chromium, as for `dom.html` |
| `pages/js/spans.html`, `want/js-spans.txt` | 127 small pages: where the pieces of an inline element with blocks in it are, what is placed by it, what is found above what, where texts end with three dots, and how far one can scroll | Chromium, as for `reach.html`. The fonts are those of this repository, with letters of 6 pixels |
| `js/collector.js`, `pages/js/collector.html`, `want/js-collector.txt` | everything a script can hold on to (closures, a stopped generator, a waiting async function, weak and strong collections; elements in no document, listeners, the parts of an element, targets that are not nodes), looked at again after timers made garbage | Node and Chromium as for the others. `browser.sh` runs every script and page a second time with `--collect-always`, which frees what is unreachable after every timer and not only when enough has gathered |
| `pages/js/net.html`, `net-extra.js`, `want/js-net.txt` | `fetch`, `XMLHttpRequest`, cookies, redirects, bodies of every kind, a script added later, against `server.omg` (which hands the page out as `/page/net.html`) | Chromium against the same server, without its own "Failed to load resource" lines |
| `pages/js/back.js`, `end.html`, `want/js-back.txt` | going back and loading again between two sites | Chromium, but for one cookie, see `back.js` |
| `pages/js/modules.html`, `mod/`, `want/js-modules.txt` | JavaScript modules in a page: when they run, what the page hears of their mistakes, import maps, `import()`, JSON, modules of other sites and what those hear | Chromium, as for `sites.html`, without its warnings; the two lines "Uncaught (in promise)" are on its console, too |
| `pages/js/webs.html`, `want/js-webs.txt` | 22 webs of up to eight modules that import from each other, in circles too, with `await` in some: the order in which they run and what each sees | the webs were made up at random; Chromium |
| `pages/js/read.html`, `want/js-read.txt` | what scripts see of a page that is still being read, `document.write()` in all places and pieces, `document.open()` and `close()`, controls whose form stands elsewhere, comments, `<!DOCTYPE>` and `<?target?>` as nodes | Chromium, as for `dom.html` |
| `pages/js/tops.html`, `want/js-tops.txt` | `let`, `const` and `class` at the top of scripts: seen by later scripts, by handlers and modules, beside properties of the window with the same name, declared twice | Chromium, as for `dom.html` |
| `pages/js/handlers.html`, `want/js-handlers.txt` | `onclick="..."`: what the names in it mean, the function it becomes, what is wrong with it; `el.onclick` and its turn among the listeners; `AbortSignal` and listeners that go with one | Chromium, as for `dom.html` |
| `pages/js/broken-off.html` | the scripts of a page that goes to a file which is saved, and then goes on | by hand |
| `pages/js/arrive.html`, `want/js-arrive.txt` | `load` and `error` of `<link>` and `<style>`, when they are changed, taken out and put back | Chromium, as for `net.html` |
| `pages/js/csp.html`, `csp-end.js`, `want/js-csp.txt` | a page with a `Content-Security-Policy`, which tries what that rules out | Chromium, as for `sites.html` |
| `pages/js/sites.html`, `sites-end.js`, `want/js-sites.txt` | a page of `www.example.com` that asks its own site and two others for everything in every way (`fetch`, `XMLHttpRequest`, scripts, style sheets, a form, `pushState`), and what the servers heard | Chromium, with `--host-resolver-rules` that lead every name to `server.omg`, which plays all the sites. The browser goes through the same server as its proxy |
| `memory.sh`, `memory.script`, `pages/js/forget.html` | what is still known in the next run, in another browser at the same time, after one was stopped by force; a page that wants the user to lose it; a user who looks at the history in a window (`omg-desktop --script`) | by hand: what was put in has to come out, and the files are searched for what was forgotten |

| `files.txt` | 245 answers of servers (address, headers) and what the file is called then | made up at random, and answered by Chromium; changed by hand where the browser is more careful on purpose (devices, `.lnk`, a `-` in front, only the last part of a name with folders) |
| `saving.sh`, `saving.script`, `pages/js/saving.html`, `pour.omg` | files that pages and users save, from a server that sends slowly, in chunks, or not to the end | by hand: the files on the disk are compared with what was sent |
| `windows.script`, `pages/js/windows.html` | a user who opens windows in every way there is; what the servers heard | by hand, from the same rules as `rules.txt` |
| `controls.script`, `pages/js/controls.html` | a user who clicks on menus that show several lines and drags sliders, and what the page hears of it | Chromium, with the same clicks |
| `choosing.script`, `pages/js/choosing.html` | the same user in menus with groups, with several choices, with Ctrl, Shift and the wheel; and a box that stays where it is, in something see-through that also holds glass | Chromium, with the same clicks |
| `rolling.script`, `pages/js/rolling.html` | the same user with a wheel, keys and the bars of boxes that scroll in boxes that scroll | Chromium, with the same steps; by hand for the bars, which look different on each system |
| `sending.script`, `pages/js/sending.html` | a user who fills in a form, forgets a field, clicks labels, presses Enter, and chooses files | Chromium, with the same steps; by hand for the files |
| `pointing.script`, `pages/js/pointing.html` | the mouse over a menu that opens, buttons, a field, a slider that catches it: which rules hold, and what the page hears | Chromium, with the same steps |
| `trouble.script`, `pages/js/trouble.html` | a user who goes elsewhere, types and closes windows while files come, and pages that want more than they may have | by hand; each step is a mistake that a review has found |
| `bookmarks.sh`, `bookmarks.script`, `pages/bookmarks.html` | bookmarks, and a file with them as other browsers write it | by hand |

The private keys of the certificates were thrown away: nothing here
can sign anything. The handshake tests make a fresh key each run.

`wycheproof.omg run` also reads the project's own `.json` files, so
the sets that are not kept here (they are large) can be tried too:

```sh
omg --build tests/browser/wycheproof.omg wycheproof
./wycheproof run path/to/testvectors/rsa_signature_8192_sha512_test.json
```

A failure names the file and the question's number (`tcId`), under
which the `.json` file says what the question is about.

`timing.omg` is not a test. It prints how far the time of each sum
depends on its secrets, the figures `docs/11-browser.md` quotes.

The layout and painting pages hold no text, because which fonts a
machine has decides how wide text is. For the same reason the pages
with scripts ask only for the sizes of boxes whose sizes CSS gives.

To make the answers of a page again after changing it, open it in
Chrome or Chromium and copy the console; `Math.tan` and other sums
whose last digit may differ between machines are printed with
`toFixed`.
