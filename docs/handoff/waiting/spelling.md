# Checking of spelling (second part of G70, decision number 73 reserved): half done, put aside on 2026-12-29

Branch `claude/spelling-179859856613211` (`4929c1177`): the last two commits, both rough. What stands below them is an older state of the
repairs to the word processor that are in pull request 218. Nothing in a window uses it yet, and it has no tests in the repository.

## What is there (tools/spell, about 1,600 lines)
| File | What it does | State |
| --- | --- | --- |
| `hunspell.omg` | reads `.aff` and `.dic`, the dictionaries of LibreOffice, Firefox and Chrome | done; 40 dictionaries read |
| `book.omg` | packs one into a file that opens in 1 to 60 ms; a word is found in about 0.3 µs | done |
| `check.omg` | is a word right? affixes, joined words, capitals, breaks | done, see below |
| `near.omg`, `guess.omg` | what was probably meant | works; order of the guesses can be better |

It also moves capital letters from tools/apps/writer/fonts.omg to `unicode.large` in tools/draw/unicode.omg. The suite `writer`
was not run after that.

## Compared with Hunspell 1.7.2 (made-up words, right and wrong)
- 666,643 words in 40 languages: 257 other answers. Hungarian 82 (its own rules for joined words are not there), Danish 35, Galician
  19, German 15, Slovenian 14, all others 10 or fewer. Many are words in capitals with a hyphen, which Hunspell refuses and we
  take on purpose ("GLIDING-CITIBANK").
- Danish is slow for wrong joined words, about 2 ms each.
- Guesses, how often the right word is first / in the first three / in the first seven, ours and Hunspell's. English: 1,574 real mistakes
  that people make; the others: about 220 words each with one or two made-up mistakes, so within a few percent by chance.

| | ours | Hunspell | ms for a word |
| --- | --- | --- | --- |
| English (US) | 84 / 93 / 95 | 85 / 96 / 97 | 13 |
| German | 81 / 92 / 95 | 82 / 90 / 92 | 88 |
| Dutch | 82 / 87 / 88 | 69 / 75 / 75 | 86 |
| French | 84 / 92 / 95 | 77 / 88 / 89 | 194 |
| Spanish | 86 / 94 / 96 | 81 / 87 / 90 | 35 |
| Italian | 86 / 95 / 96 | 82 / 93 / 94 | 60 |
| Polish | 82 / 90 / 91 | 82 / 91 / 93 | 170 |
| Russian | 88 / 97 / 97 | 87 / 95 / 95 | 42 |
| Swedish | 92 / 96 / 97 | 80 / 85 / 86 | 169 (4 s at worst) |
| Turkish | 86 / 94 / 96 | 78 / 83 / 86 | 46 |

## Which dictionaries may come with OMG
- Free licences: English US and GB (MIT and BSD), Dutch (BSD-3 or CC-BY, OpenTaal), Russian (BSD-3), Turkish (MIT, 5 MB packed). From the npm
  packages `dictionary-en`, `-en-gb`, `-nl`, `-ru`, `-tr`, each with its licence file.
- MPL or copyleft: French, Spanish, Polish, Portuguese, Korean (MPL among others), German, Italian, Ukrainian, Vietnamese (GPL), Hebrew
  (AGPL). Not to come with OMG; somebody adds them from a file (`.aff` and `.dic`, `.oxt`, `.xpi`).

## What comes next
1. `guess.omg`: what the dictionary itself gives as a mistake ("f" for "ph") should come first ("fonetic" gives "phonetic" only as the fourth);
   no guesses with a hyphen at the end; an end to the time that joined words take.
2. `text.omg` (the words of a text; leave out addresses and numbers; no Chinese or Japanese), `files.omg` (where dictionaries lie, like
   tools/typing/files.omg; the user's own words), a program that makes the data, `LICENSES.txt`.
3. The word processor: marks under wrong words by the language of each text, in idle moments; the menu of the right button; F7;
   a dialog for dictionaries. Then texts in 18 languages, help page in 19, a command `spell`, `tests/spell` with small
   dictionaries of our own, decision 73, a line in tools/os/system.toml. Later mail and the text editor.

The comparison was made with ctypes on libhunspell and the dictionaries of Debian's `hunspell-*` packages. The list of real mistakes came
from Wikipedia and codespell; neither may go into the repository.
