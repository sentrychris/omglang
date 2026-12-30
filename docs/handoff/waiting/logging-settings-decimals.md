# Standard library: decimals, YAML, UUIDs, character sets, mail, images

State of 2026-12-30, 02:30 UTC. Branch `claude/project-thread-afch99` on GitHub. Nothing of it is on main yet, and there is no pull request.

**Take commit `b08aa5c46`.** The one after it, `4c32d743a`, is an unfinished beginning of `std/image`. The head of the branch is a joining commit whose
second parent is `4c32d743a`; its first parent is only the branch's own past.

Base: `628b2f819` ("stack-8"), the joined but not yet merged state of the language, which is in the history of this branch. The commits
`628b2f819..b08aa5c46` are what is new here. Everything before that (std/decimal, std/yaml, std/uuid, std/charset, `to_data()`) is in the base already.

## Done

| What | Where | Decision |
| --- | --- | --- |
| Exact decimals | `std/decimal.omg` | ADR 111 |
| YAML | `std/yaml.omg` | ADR 113 |
| Objects in JSON and YAML (`to_data()`), `json.parse(text, {numbers: decimal.of})` | `std/json/objects.omg` | ADR 114 |
| UUIDs | `std/uuid.omg` | ADR 118 |
| Mails written, read and sent | `std/mail.omg`, `std/mail/`, `std/smtp.omg` | ADR 119 |
| Texts in older character sets, also in pieces (`charset.Reader`) | `std/charset.omg`, `std/charset/` | ADR 121 |

Logging and settings (`std/log`, `std/config`) were made by the thread for the rest of the standard library, not here.

Six of the new commits repair places where the parts of stack-8 did not fit each other: hints in `src/compiler.omg`, `tools/lsp/analysis.omg`,
`tools/sheet/csv.omg`, `tests/kept/names.omg`, `tests/types`, `tests/library/decimal_test.omg`. Each is a commit of its own.

## What passed (Linux x86-64, bin/ built from these sources)

- `library` for decimal, mail, smtp and charset, in five ways (machine code in memory, interpreter, built, C, JavaScript). decimal, mail and charset also beside Python.
- `docs`, `syntax`, `types`, `lsp` and `sheet`, each once, on one of the last six commits and not all on the same one. `manual` ran before the six repairs named above and not again.
- std/smtp by hand with a real Postfix 3.8.6 (TLS, STARTTLS, passwords, refused people, 200 mails on one connection), before its last repairs.

On GitHub's Windows, ARM and Intel Mac `library` ran on the commit before the last test repairs. smtp and charset passed on all three. decimal failed
everywhere and mail on Windows, both through faults in the tests that `b08aa5c46` repairs; **that repair ran on Linux only.**

## Broken or not tested

- **`library` fails on the base, not through these commits:** "std/unicode, every character as in Python" (none is shown as the word `none` since ADR 115, the
  comparison expects nothing there) and "std/io: the pipes of a program", on Windows, ARM and Mac; "std/log: whoever reads the log has ended" on the Mac. Causes of the last two not looked at.
- **`kept` has 1 failure of 113:** `crypto.sha256` and `crypto.hmac_sha256` give Bytes and gave List; `workers.map` wants another kind for `items`.
  Either that comes back, or `tests/kept/names-changed.txt` gets the reason.
- Sending with a token (XOAUTH2) was tried against an imitation only, and no mail server outside of the container was ever used.
- The whole test run (`tests/run.sh` without names) never ran on this state.

## Traps

- `bin/` on this branch does not fit `src/`. Run `scripts/build.sh` twice before testing, and commit `bin/` in a commit of its own (AGENTS.md).
- Do not rebuild `bin/` or switch branches in a tree while suites run in it: they fail for no other reason.
- `LIBRARY="mail smtp" CFLAGS=-O0 tests/run.sh library` runs only those modules, in under a minute.
- A new module needs: `tests/library/NAME_test.omg`, a place in `tools/doc/std.toml`, its name in `CC_STD` in `src/compiler.omg`, an ADR with its row in `docs/adr/README.md`,
  and `docs/std` made again: `bin/omg tools/doc/omg-doc.omg --out docs/std --contents tools/doc/std.toml std/*.omg`.
- Python programs beside a test need `encoding="utf-8"` and `newline="\n"`, or they fail on Windows only.

## std/image, begun (`4c32d743a`, ADR 134 is reserved, not written)

`std/image/` has copies of the readers and writers of `tools/draw`. Nothing imports them and nothing was tested. `jpeg.omg` and `webp.omg` are changed so that `decode(b, most)`
gives `[width, height, data, harm]`, with `harm` "" for a whole file. `png.omg`, `gif.omg` and `sizes.omg` are only cut out of `tools/draw/image.omg` and do not compile yet
(`MAX_PIXELS`, `zip.first`). `std/image.omg` itself does not exist. The plan:

- `image.kind(b)`, `image.info(b)` (kind, width, height without decoding), `image.unpack(b, {most, partly, upright})`, `image.thumbnail(b, width, height, options)` (large JPEGs at an eighth, `jpeg.eighth`).
- `Image(width, height, pixels)` with four bytes for each pixel: `resize`, `fit`, `cover`, `crop`, `turn(degrees)`, `mirror`, `on(color)` give a new one; `set`, `fill`, `paste` change it;
  `pack("png", {level})`, `pack("jpeg", {quality, background})`. A PNG writer has to be written.
- A damaged or cut file is a ValueError unless `partly`. Place and camera (Exif) are never written; a colour profile is kept when it is RGB.
- Tests: the pictures and check sums in `tests/draw/{png,jpeg,gif,webp}`. Afterwards, in a commit of its own, `tools/draw` can stand on it.

## Next

1. Join `628b2f819..b08aa5c46` with whatever state of the language goes to main next.
2. The two groups of failures under "Broken".
3. `std/image`, then `std/msgpack` (not begun).
4. Small: an example with cents on the page of std/decimal (`decimal.of(cents).divide(100, 2)`); `csv.stringify` given dicts could name `stringify_dicts` in its error.
5. For the backlog: `tools/mail` could stand on std/mail and std/smtp, `tools/browser/charsets.omg` on std/charset.

The branch `claude/project-thread-afch99-mail` is an older copy and can be deleted.
