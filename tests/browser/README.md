# Fixtures of the browser's tests

`tests/browser.sh` runs these. `check.omg` asks one part of the
browser one question and prints the answer; `server.omg` is a web
server that answers awkwardly on purpose.

Where the expected answers come from:

| File | What it is | Made with |
|------|------------|-----------|
| `vectors.txt` | 101 questions with answers: SHA-2, HMAC, HKDF, ChaCha20-Poly1305, AES-GCM, X25519, ECDH and ECDSA on P-256 and P-384, RSA signatures (PKCS #1 v1.5 and PSS) | Python's `hashlib` and the `cryptography` package; the first two X25519 lines are the examples of RFC 7748 |
| `wycheproof/*.txt` | 5,117 questions with answers for the same algorithms, made to catch known mistakes | [Project Wycheproof](https://github.com/C2SP/wycheproof), Apache License 2.0 (`wycheproof/LICENSE`), as packed in version 0.7.0 of the Rust crate `wycheproof` (its vectors are of 10 September 2026). `wycheproof.omg pack` turned each `.json` file into one question to a line and left out the explanations, and what TLS has no use for: AES keys of 192 bits, nonces that are not 12 bytes, PSS salts not as long as the hash |
| `rsa-edges.txt` | RSA signatures at the edges of what is accepted: the largest key, the longest exponent, and seven that are right by the sums and must be refused | Python: a modulus made of many 256-bit primes, and `pow` |
| `pki/chain-maze.pem` | a server certificate and seven authorities with one name and one key, so that each vouches for all the others | `openssl req -x509` seven times with the same key and another serial number |
| `pki/trust.pem`, `trust-device.pem` | a second list of authorities: a root, a root that may issue only server certificates (`pathlen:0`), and a device's self-signed certificate, which is no authority; the last also by itself | `openssl req -x509`, P-256, valid for a hundred years from December 2026 |
| `pki/chain-by-device.pem`, `chain-past-limit.pem`, `chain-named.pem`, `chain-mail.pem`, `chain-odd.pem`, `chain-brief.pem` | chains under those for `bank.test`: signed by the device; one authority too many; an issuer with a critical limit to `corp.test`; an issuer for mail only; a critical extension that means nothing; an issuer that ran out in January 2027 | `openssl x509 -req -extfile` |
| `chains.txt`, `want/chains.txt` | 27 more chains, one to a line: old roots, an authority's certificate for its own next key, limits to names and addresses kept, broken and badly written, keys that may not sign | `openssl x509 -req -extfile`, and for the extension written twice a few lines of Python around `openssl dgst -sign`; the answers were compared with `openssl verify`, which lets three pass that are refused here: a `*` that covers a forbidden name, a server key that may only encipher, and 400 names under 300 limits |
| `names.txt` | names of organisations written in each kind of text a certificate may use, and whether one is inside the other | a few lines of Python |
| `pki/*.pem` | the others: certificates only, no keys: a root (RSA 2048), an issuer under it (P-384, may sign servers only), server certificates under that (P-256), one signed by the root with RSA-PSS, one that ran out after a day, one signed by a certificate that may not sign, one with a bit flipped, one self-signed | `openssl req` and `openssl x509`, valid for a hundred years from November 2026 |
| `pages/*.png`, `*.gif` | 44x30 pictures: colour, colour with alpha, 16 colours, grey; a plain GIF and an interlaced one with a transparent colour | Pillow; the checksums in `browser.sh` are of Pillow's own pixels (with transparent pixels black) |
| `pages/*.jpg` | baseline 4:2:0, progressive 4:4:4, grey | Pillow; JPEG decoders may differ in the last bits, so the checksums are this decoder's, recorded when its pixels were within 2 of Pillow's |
| `pages/twenty.gz` | `dom.html` twenty times over, gzip -9 | Python's `gzip` |
| `pages/dom.html`, `want/dom.txt` | awkward HTML and the tree it should become | by hand, the tree read through once |
| `pages/boxes.html`, `want/boxes.txt` | boxes without text, and where each must be | by hand: every line of `boxes.txt` was worked out from the CSS rules before it was kept |
| `pages/paint.html` | borders, a gradient, round corners, a see-through disc, pictures | its checksum is the same from the Linux and the Windows build |
| `pages/text.html` | text in the browser's twelve usual faces, drawn with `OMG_FONTS=tools/draw/fonts` | its checksum is the one that the browser gave before its fonts moved to `tools/draw/`, on a Linux with the same Liberation fonts |
| `ways.txt`, `want/ways.txt` | 136 small pages in which text runs from left to right, from right to left, or both, and where each letter and each piece of an element must be | the first 21 by hand, the others by a program that puts words, elements and styles together at random; the answers are Chromium's (`node tests/browser/ways.js`, which needs Playwright) |
| `Blocky-Regular.ttf` | the font of those pages: every letter is a box half as wide as the font is large, so that no two programs differ in how wide a word is | a few lines of Python with fontTools |
| `pages/ways.html` | Hebrew, Arabic and Thai in paragraphs, lists, a table and a form, drawn with `OMG_FONTS=tools/draw/fonts` | the checksum was kept after the picture had been compared with Chromium's by eye |
| `urls.txt`, `want/urls.txt` | addresses to take apart and links to resolve | by hand |
| `js/*.js`, `js/want/*.txt` | scripts for the JavaScript engine alone (`tools/browser/js/run.omg`), each printing lines | `TZ=UTC node script.js` with Node 22: the engine must print the same, byte for byte |
| `js/char-zero.js` | strings with the character of code 0 in them | Node, as the others. Not run where `omg --build` goes through C (macOS): a string of the C runtime ends at its first NUL, see `docs/06-runtime.md` |
| `js/differences.js` | what the engine does differently from Node, on purpose or not yet (no holes in arrays, no BigInt, strings counted in characters and not in UTF-16 units, ...) | by hand; its answers are the engine's own, so that a change in any of them is noticed |
| `pages/js/dom.html`, `events.html`, `want/js-*.txt` | pages whose scripts read and change the tree, send events, fill in forms, set timers, ask for styles and sizes, and print what they find with `console.log` | Chromium (through Playwright) opened the same file; the lines are its console |
| `pages/js/keys.html`, `keys.txt`, `want/js-keys.txt` | a page with everything that Tab can go to or must not, the keys that are pressed on it, and what its scripts see: events, colours of `:focus`, what is in sight | the same keys in Chromium (`node tests/browser/keys.js`) |
| `pages/js/focus.html`, `want/js-focus.txt` | who has the keyboard after scripts call `focus()` on elements that are new, hidden, switched off or far down, take the element away, or when the page says `autofocus` | the same page in Chromium (`node tests/browser/keys.js`) |
| `js/collector.js`, `pages/js/collector.html`, `want/js-collector.txt` | everything a script can hold on to (closures, a stopped generator, a waiting async function, weak and strong collections; elements in no document, listeners, the parts of an element, targets that are not nodes), looked at again after timers made garbage | Node and Chromium as for the others. `browser.sh` runs every script and page a second time with `--collect-always`, which frees what is unreachable after every timer and not only when enough has gathered |
| `pages/js/net.html`, `net-extra.js`, `want/js-net.txt` | `fetch`, `XMLHttpRequest`, cookies, redirects, bodies of every kind, a script added later, against `server.omg` (which hands the page out as `/page/net.html`) | Chromium against the same server, without its own "Failed to load resource" lines |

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
