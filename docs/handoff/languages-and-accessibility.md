# Languages, accessibility and packages: where this work stands

As of 2026-12-29. It covers text in
every direction, the screen reader and its voice, Braille displays, input
methods, the desktop in 19 languages including English, the help window, and packages with the
Software program. How each part works stands in its own guide; this page has
what the guides do not say.

| Part | Guide | Decision | Suites |
| ---- | ----- | -------- | ------ |
| Drawing text: right to left, joined letters, Indic scripts, emoji | `tools/draw/README.md` | | `draw` |
| Screen reader, contrast, magnifier, keyboard only | `tools/desktop/reader/README.md`, `tools/ui/README.md` | [19](../adr/0019-reading-the-screen-aloud.md) | `reader`, `desktop-shell`, `ui`, `login` |
| Voice, 19 languages | `tools/speech/README.md`, `tests/speech/README.md` | | `speech` |
| Braille | `tools/braille/README.md`, `tests/braille/README.md` | [35](../adr/0035-braille-displays.md) | `braille`, `reader`, `login` |
| Input methods, the list of emoji | `tools/typing/README.md`, `tests/typing/README.md` | [21](../adr/0021-input-methods-in-the-program.md) | `typing` |
| Texts, dates, sorting in 18 languages besides English | `tools/lang/README.md` | [26](../adr/0026-the-desktop-in-other-languages.md) | `lang` |
| Help pages, `man`, F1 | `tools/help/README.md` | | `help` |
| Reading scans | `tools/ocr/README.md` | [66](../adr/0066-reading-scans.md) | `ocr`, `scan`, `documents` |
| Packages, `omg-pkg`, Software | `docs/13-packages.md`, `docs/14-keeping-a-list.md` | [11](../adr/0011-packages.md), [46](../adr/0046-programs-for-everybody.md), [81](../adr/0081-packages-for-everybody.md) | `pkg`, `software`; `tests/pkg/web.sh` by hand |

## What a new program with a window has to do

1. Every text goes through `tools/lang/say.omg`, or to the toolkit as a plain
   string, which looks it up. Then `omg tools/lang/collect.omg` puts it into
   `tools/lang/data/*.po`, and somebody translates it in all of them;
   `collect.omg --check` and the suite `lang` find what is left. Never build a
   sentence out of pieces: `say.fill("Copy {1} to {2}", [...])`. A word with
   two meanings: `say.meant("of a stick", "Format")`. An error of the system is
   shown with `tools/lang/errors.omg`, never with `f"{e}"`, and what a command or a service said with `tools/lang/heard.omg`.
2. Every control has a name. A line that changes by itself has the role
   `status` and a short form in `news`; a warning has the role `alert`; pages
   that take turns have the role `region` and a name; a list says with `empty`
   why there is nothing in it.
3. A help page in `tools/help/pages/en/programs` (or `commands`, with every
   option). The suite `help` compares the pages with the programs.
4. Look at it in German (long words), Arabic (everything in the mirror) and
   Japanese: `OMG_LANGUAGE=ar omg tools/apps/...`. Widgets count x in the
   direction of reading and need nothing for that. Rows of buttons are a
   `ui.Flow`, because they do not fit in every language.
5. Hear it: `READER_KEEP=1 tests/run.sh reader` writes down what is said
   now; then look at the difference.

## What is not there

- **In English only:** everything on a terminal, with the help pages of the
  commands; the installer without a window; the report that "First try" writes on a stick,
  because it goes to whoever works on OMG OS; what is wrong with a Wi-Fi adapter where only its
  driver's author can do something about it (the window says that it is English); why a disk of Windows or Linux cannot
  be read, where that is rare (`not supported: …` in `tools/os/foreign`); what a printer says in its own words; the
  two menus at the start that choose between systems (they show only when somebody holds a key, and the one of the BIOS
  has no letters but those of ASCII); which rule of TLS a server has broken (the browser says in all languages that it
  has broken one, and the rule in English behind it).
- The screen that asks for the password of an encrypted disk speaks all languages
  ([how](../../tools/os/crypt/README.md#the-parts)), but nothing reads it aloud, and no Braille display works there. Letters
  of a typed password that Inter does not have, such as Hebrew ones, are boxes when somebody has them shown.
- Reading scans (`tools/ocr`, item G67). [What it cannot do](../../tools/ocr/README.md#limits) stands in its guide:
  handwriting, Japanese and Chinese from top to bottom, TIFF. What would help most, in this order:
  - Pages that are pale, noisy or full of unknown words take 5 to 20 seconds, because all scripts and
    sides are tried one after the other (`_script` and `_language` in `read.omg`). Trying them at the same
    time would cost nothing in quality.
  - The order of what is read on pages of magazines with many photos (`layout.omg`).
  - Copying the words of a photo in Pictures. The reader can do it, the window has no way to it.
  - More languages. `ocr -L` lists what there is; Tesseract has networks for 100 more
    (`make_models.omg` takes the lists of words out of a file, and `languages.omg` needs a line).
  - It was measured with few pages in most scripts, and most of them are old: whoever has scans of today's letters
    with their text should measure again. No real scanner has been tried with it.
- Bluetooth displays, and those with a protocol of their own. Braille displays
  on USB that speak HID work on Linux and on OMG OS, at the login screen too; `tests/os-system.sh`
  plugs an imitated one into QEMU.
- Cantonese and Cangjie, a font with the Japanese shapes of the signs.
- Programs without our toolkit say only their title.

## What nobody has tried

Say so whenever these parts are described.

- **No native speaker** has read the translations, heard the voices or
  written with the input methods. Claude translated all texts. The voices were
  measured with programs that listen (`tests/speech/README.md`): that finds
  sounds that are wrong, not a voice that is unpleasant.
- **Nobody who is blind** has used the screen reader, and nobody who reads
  Braille has seen the output. No real Braille display was ever plugged in;
  the tests imitate two kinds (`tests/braille/things.omg`).
- The texts of the film player, Wi-Fi, batteries and sound cards came last. They were
  looked at on the screen in three languages, not in all as the others.
- `omg-pkg` over HTTPS only spoke with OpenSSL's server on the same computer,
  and no source of anybody is on the web yet.

The best next step is not more code. It is one person who uses such a
display or a screen reader every day, and one reader for each language.

## Rules that are easy to break

- **Licences.** These were only compared with, and nothing of them may be
  copied: espeak-ng, liblouis, BRLTTY, NVDA, CC-CEDICT, libchewing, the rule
  book of Unified English Braille, translations of other systems. Data that
  is in the repository says where it comes from (`LICENSES.txt` beside it, or the head of
  the file). Share-alike licences (CC BY-SA) do not go in, although word pairs
  of open-gram would make Chinese about three points better.
- **The English voice stays as it is**, to the bit: `tests/speech` has a sum of it.
- Adding a language means: `tools/lang/data/CODE.po`, `places/CODE.po`, a
  keyboard, `tools/speech/tongues/`, `tools/braille/codes/`, help pages,
  `tests/braille/CODE.txt`. `tools/lang/README.md` has the order.
- Sort and search names with `tools/lang/order.omg`, never with `<` and
  `str.to_lower`. Names of keys: `tools/lang/keys.omg`.
- Traditional Chinese is a language of its own (`zh-Hant`), not a font for
  `zh`; `say.in_chinese()` is true for both.
- Programs that work as root for a window get its language from the login
  service; on a terminal they speak English.

## Traps

- An X11 request has at most 65,535 words, so long properties are sent in
  pieces (`set_property`).
- Two procs with one name in a file: the later one wins, silently.
- A variable of a module that is assigned anew there keeps its old value for
  whoever has imported it. Change a dict or a list in place, or ask a proc.
- `x or ""` gives true or false, not `x`.
- A window that does not answer within 0.4 seconds is called by its title
  alone. Tests start the reader with `--patience 5000`, because machines
  under load are slower.
- `audio_write` raises when the sound server has ended.
- Tests set `XDG_DATA_HOME`, or they change the learned words of whoever runs
  them. A script for `omg-desktop --script` ends with `quit`, or it waits 200 s.
- Built programs contain the path of their source, so `omg-pkg` builds in a
  fixed directory to get the same bytes. For everybody that is
  `/var/cache/omg/packages/build`. Changing `archive.pack` or
  `std/deflate/packing.omg` changes the hashes of newly packed archives.
- The content hash in `omg.lock`, `releases/` of a list and authors' signatures is
  that of the uncompressed archive, so the packing may change. The order and the headers in
  `archive.packed` may not: every signature would be wrong.
- What a new builtin can reach has to go into `BY` or `HARMLESS` in `tools/pkg/reach.omg`.
  Until then it counts as able to do anything, and `tests/pkg/parts.omg` fails.
- The public list of packages is prepared and not set up (2026-12-29). That needs an account, and keys that only
  its owner has: [the steps](../14-keeping-a-list.md#setting-one-up). Its two workflows have never run on GitHub.
- [OMGFS 3](../../tools/os/OMGFS.md) allows 255 bytes in a name.
  [Packages](../../tools/pkg/names.omg) keep their own limits of 40 bytes
  for a package or program and 56 for each part of a path.
- The whole system takes about 700 MB. Its disk has 1024 MiB, and the installer
  wants about 1.5 GB, because it keeps room for a second system. Tests that
  install need disks larger than that: on a smaller one the installer does not
  go on, and the test only says that the next page never came.

## How mistakes were found

- Copies of the window tests, run in every language, that save a picture and
  the outline of every state. Then all pictures were looked at. This found
  texts that were cut off, English left over, and arrows that pointed the wrong way.
- Dates, plurals, numbers and sorting were compared with `Intl` in node
  (`tests/lang/expected.js`); lines and carets with Chromium; Vietnamese
  typing with UniKey; Braille with liblouis; signatures with OpenSSL and signify.
- Users who press anything (`tests/desktop-shell`, `tests/braille/user.omg`):
  after each step the outline, what is said, and what is on the display have
  to agree.
- The sound of a machine in QEMU, recorded and given to a program that
  listens: `-device intel-hda -device hda-output -audiodev wav,...`.
