# Writing Chinese, Japanese and Korean

These need thousands of signs, and a keyboard has a hundred keys. An input
method turns what is typed into what is meant: `nihao` into 你好. The
[toolkit](../ui/README.md) brings the ones in this folder to every field
of every program, the [terminal](../apps/term/README.md) and the
[browser](../../docs/11-browser.md) to theirs. They run inside the program
that is typed into: nothing else hears the keys.

## Using them

In the settings, page "Keyboard", choose Chinese, Japanese or Korean. The
bar then shows which letters are on (ABC or 中, あ, 한); a click on that
changes it, and so does the logo key with Space, or the key that keyboards
of Korea and Japan have for it. With `omg-desktop --layout cn` the
desktop starts with one. What is not finished is underlined. A field for a
password always gets plain letters.

**Korean** (`kr`): the usual keyboard, Dubeolsik. Letters become syllables
as they are typed, Backspace takes away one letter of a syllable.

**Chinese** (`cn`): pinyin, in simplified characters. The likeliest text is
on top of a list.

| Key | |
| --- | - |
| Space | takes the text that is marked |
| 1 to 9 | takes that one |
| Up, Down; Page Up, Page Down, `-`, `=` | another one, other pages |
| `'` | between two syllables: `xi'an` is 西安, `xian` is 先 |
| `v` | ü |
| Enter | leaves the letters as they are |
| Escape | forgets them |

The first letters of the syllables are enough for words (`nh`). When
a word is taken that is shorter than what was typed, the list goes on with
the rest. Signs are written in their Chinese form (，。？).

**Japanese** (`jp`, or `jp-us` for an American keyboard): letters become
hiragana, in all the usual spellings (`shi`, `si`), and the space bar turns
those into a text with kanji.

| Key | |
| --- | - |
| Space, Down; Up | the text, then the next choice; the last one |
| Left, Right | the part of the text that is chosen for |
| Shift and Left, Right | that part becomes shorter or longer |
| F6, F7, F8, F9, F10 | hiragana, katakana, narrow katakana, wide and plain letters |
| Enter, or going on to type | writes it |
| Escape | back to the hiragana, and then forgets them |

What somebody has chosen comes first the next time. It is remembered in
`~/.local/share/omg/typing`, in files that nobody else may read, and stays
on the computer. The settings have a button to forget it.

## How often is it right?

The text that is offered first, compared with what was meant, December
2026 (`tests/typing/measure.omg`; `samples.py` beside it makes the texts):

| | Texts | Right as a whole | Characters right |
| - | - | - | - |
| Chinese, a newspaper | 1,200 | 43 % | 86.4 % |
| Chinese, reviews in shops | 2,400 | 48 % | 87.8 % |
| Japanese, manual pages | 1,500 | 75 % | 97.3 % |
| Japanese, 205 lines that Mozc gets right | 205 | 74 % | |

A conversion took 1 to 3 milliseconds on a cloud machine. The texts are
pieces of 4 to 20 characters in Chinese and 7 to 30 in Japanese, without
anything before them, and programs said how they sound, which is not
always right either.

The Chinese sentence is a guess by how common each word is, with no
regard to which words stand together, so it takes a wrong one of two that
sound alike about once in eight characters; for single words the list has
the rest. Pairs of words from the project open-gram made it three points
better, but its licence would have applied to the file.

Nobody who writes these languages every day has tried them yet.

## How it works

| File | |
| ---- | - |
| [`methods.omg`](methods.omg) | What a method is, and which keyboard has which |
| [`hangul.omg`](hangul.omg) | Korean: nothing to look up, only how letters go together |
| [`pinyin.omg`](pinyin.omg) | Chinese: every way to cut the letters into syllables, and the cheapest row of words |
| [`kana.omg`](kana.omg), [`romaji.omg`](romaji.omg) | Japanese: letters to syllables, the cheapest row of words, and its parts |
| [`files.omg`](files.omg) | Finds the words, and keeps the user's own |
| [`make_pinyin.omg`](make_pinyin.omg), [`make_kana.omg`](make_kana.omg) | Write the files in `data/`, and say from what and how |
| [`data/`](data/LICENSES.txt) | `pinyin.words` (1.3 MB, 130,000 words) and `kana.words` (6.9 MB, 345,000 words), and whose they are |

The Japanese words and their costs are those of
[Mozc](https://github.com/google/mozc), the free part of Google's input
method. It has 1.3 million words and knows for 2,662 kinds of them what
each costs before each other. Here the rare words are left out, and kinds
that behave alike are one. Of the 205 lines, a trial with all of Mozc's
numbers got 163 right, and this gets 151.

A program looks for the data in `typing/` beside itself, in the
repository that it is run from, and in `/usr/share/omg/typing`, where
OMG OS has it. `OMG_TYPING` names another folder. Without the data it
writes the letters that are on the keys.

### In a program of your own

With the toolkit there is nothing to do: `Field` and `Area` take part. A
widget that draws its text itself says `writes()`, and shows what is not
finished in `hold()`, or lets the toolkit draw it on top
([`tools/ui/typing.omg`](../ui/typing.omg)). Without the toolkit:

```omg
import "tools/typing/methods.omg" as methods

alloc m := methods.make("cn")
for c in "nihao" { m.key(c, 0) }
emit m.shown().text                 # ni hao
emit m.list().items[0][0]           # 你好
m.key("space", 0)
emit m.out                          # 你好
```

### Another language

A method is an object with the methods that `methods.omg` lists. It gets a
name there, a keyboard in `METHODS` in
[`wire.omg`](../desktop/server/wire.omg), and a title and a sign in
[`keyboard.omg`](../desktop/server/keyboard.omg).

## Limits

- Chinese is simplified, and by pinyin only: no traditional characters,
  no Zhuyin, Cangjie or strokes.
- Japanese is typed in Latin letters only, not in the kana that are
  printed on the keys, and Korean only on Dubeolsik, without Hanja.
- No guesses before a word is complete, and no words added by hand.
- Characters have the shapes that are usual in China, also in Japanese
  texts: there is one font for all three.
- Programs without the toolkit get what is on the keys. On other desktops
  programs of ours do not use the input methods of the desktop.

Tests: `tests/run.sh typing`
([`tests/typing/`](../../tests/typing/README.md)).
