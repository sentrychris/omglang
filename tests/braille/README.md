# The tests of Braille

`tests/braille.sh` tests [`tools/braille/`](../../tools/braille/README.md)
with these programs:

| | |
| - | - |
| `braille_test.omg` | from texts to cells, in 19 languages |
| `typing_test.omg` | back from cells to texts, at once and cell by cell as somebody writes them |
| `parts_test.omg` | the row that a display shows a piece of, what its keys mean, and devices that send nonsense |
| `display_test.omg` | whole displays of two kinds, on Linux |

What the desktop does with a display is in the suite `reader`: its scripts
`braille`, `braille-web` and `braille-term` are written for `user.omg`,
which presses the keys of a display and says what must be on it.

None of these displays exists. `things.omg` has them: what they say of
themselves, what they take and what their keys send, from the standard
for Braille displays on USB (HID, page 0x41) and, for those that speak as
Baum's do, from what QEMU imitates. They can be small, have several rows,
answer late, send too much or make no sense. `stand_in.omg` puts one where
`omg-usb-talk` would be, and in a virtual computer the fixture
`tests/fixtures/os/usb_redir.omg` plugs one in. **No real display has been
tried.**

## Where the cells come from

A line in `CODE.txt` is a text, ` | `, and its cells: `Straße | ⠎⠞⠗⠁⠮⠑`.
English and German are contracted (Grade 2, Vollschrift); `en-plain.txt`
is English without contractions.

The texts were written for these files. Their cells were made with the
program and then checked, on 2026-12-26: against the rules of each
language as far as they say something about it, and against liblouis
3.29. Where the two differ the rules were taken. Of 264 lines 194 were
the same in liblouis; the others differ in signs (Italian, Hebrew, Hindi
and Korean have newer rules than its tables), in the spaces between
words of Chinese, and in Japanese, which it cannot write from a text
with Chinese signs.

What was compared once, and is not part of the suite because the tables
of liblouis are under another licence and the books are not ours to
copy:

| | Compared | The same |
| - | - | - |
| English, Grade 2 | 185,008 different words from lists by how common they are | 99.9 % of the commonest 58,954, 99.5 % of the others |
| English, Grade 2 | 2,345 examples of the UEB rule book, cut out of its PDF by a program | 1,728; most others were cut out wrongly, all were looked at |
| German, Vollschrift | 59,470 words, by how common they are | 99.8 % |
| all, not contracted | the 1,670 texts of the desktop in each language | 85 to 99.8 % of the words; what is left are signs with newer rules |
| Chinese | 7,923 signs of the same texts | 95.5 %; the others are readings, which were looked at one by one |
| Taiwan | 9,894 signs of the same texts | 98.3 % |

Nobody who reads Braille has read any of it yet.
