# The tests of Braille

`tests/braille.sh` builds and runs `braille_test.omg`, which tests the
translation of texts in [`tools/braille/`](../../tools/braille/README.md).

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
