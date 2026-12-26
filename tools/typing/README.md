# Writing what has more signs than a keyboard

Chinese, Japanese and Korean need thousands of signs, Amharic hundreds, and
the vowels of Vietnamese come in 72 forms. A keyboard has a hundred keys. An
input method turns what is typed into what is meant: `nihao` into 你好. The
[toolkit](../ui/README.md) brings the ones in this folder to every field
of every program, the [terminal](../apps/term/README.md) and the
[browser](../../docs/11-browser.md) to theirs. They run inside the program
that is typed into: nothing else hears the keys.

## Using them

In the settings, page "Keyboard", choose one of these languages. The
bar then shows which letters are on (ABC or 中, あ, 한); a click on that
changes it, and so does the logo key with Space, or the key that keyboards
of Korea and Japan have for it. With `omg-desktop --layout cn` the
desktop starts with one. What is not finished is underlined. A field for a
password always gets plain letters.

**Korean** (`kr`): the usual keyboard, Dubeolsik. Letters become syllables
as they are typed, Backspace takes away one letter of a syllable.

**Vietnamese**: Telex (`vn`), where letters stand for marks and tones, or
VNI (`vn-vni`), where digits do.

| | Telex | VNI |
| --- | - | - |
| â, ê, ô | the letter twice: `aa` | `6` |
| ă | `aw` | `a8` |
| ơ, ư | `ow`, `uw` or `w` alone | `o7`, `u7` |
| đ | `dd` | `d9` |
| á à ả ã ạ | `s f r x j` | `1 2 3 4 5` |
| no tone | `z` | `0` |

All of them may wait for the end of the word: `tieengs` and `tiengse` are both
tiếng, and ươ needs its key once (`nuocws`). The same key once more takes it
back and stands for itself (`hiss` is his). What cannot be a syllable stays
as it was typed, so `window` and `text` need no change of the keyboard. The
tone stands where most people put it: hòa, thúy.

**Amharic and Tigrinya** (`et`): a consonant and a vowel, in the spelling that
is called SERA: `selam` is ሰላም. After a consonant, `e u i a E o` are its first
to fourth, fifth and seventh form, and without a vowel it is the sixth; `W`
makes ቋ of `qW`. Capitals are other consonants (`H` ሐ, `T` ጠ, `C` ጨ, `S` ጸ, `N` ኘ),
and so are some letters twice (`ss` ሠ, `hh` ኀ, `SS` ፀ); `'` between two keeps
them apart. `:` is ፡, `::` and `.` are ።, `,` is ፣, `` `1 `` is ፩.

**Tamil** (`in-ta99`): the keyboard Tamil99. One key for a vowel, alone or on a
consonant, and the dot is put by itself where two consonants belong together.
There is another keyboard for Tamil (`in-ta`, InScript) that needs no method.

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

**Chinese as in Taiwan and Hong Kong**, in traditional characters: with the
same letters (`tw-pinyin`), or with zhuyin (`tw`), also called bopomofo, where
its signs are on the keyboards of Taiwan ("Dachen"). `[` and `]` write 「 and 」
on both, and `{` and `}` 『 and 』.

With zhuyin a syllable is up to three signs and then its tone: `su3` is ㄋㄧˇ and
`cl3` ㄏㄠˇ, together 你好. The text appears as soon as the tone is there, and
changes with what follows. It stays open until Enter, so another word can be
chosen anywhere in it.

| Key | |
| --- | - |
| Space, 6, 3, 4, 7 | the first tone, ˊ, ˇ, ˋ and ˙ |
| Down; Space after a tone | a list: what begins at the caret, or at the end of the text what ends there |
| 1 to 9; Up, Down, Space or Enter | in the list: takes that one |
| Left, Right, Home, End | to another place in the text |
| Backspace, Delete | take a sign or a syllable away |
| Enter, or a comma, a full stop and the like (with Shift) | writes the text |
| Escape | closes the list, and then forgets the text |

The number pad writes digits. So do all keys after a click on 中 in the bar.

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

**Emoji and other signs** need no keyboard of their own. Ctrl+. (the full
stop) opens a list of them wherever text can be typed, in the terminal
and on web pages too; it is also in the menu of the right mouse button.

| Key | |
| --- | - |
| letters | what the sign is called, in the language of the keyboard or in English: `cat`, `Katze`, `고양이`, `not equal`. The beginnings of the words are enough (`gri fa`), in any order, and accents may be left out |
| `u+` and digits | the character with that number: `u+20ac` is € |
| Up, Down, Page Up, Page Down, the wheel | through the list |
| Enter, 1 to 9, a click | write one |
| Right, Left | the colours of skin that an emoji comes in, and back; those that have some are marked with › |
| Escape | closes it |

There are 7,490: all emoji of Unicode 17, and signs of writing, money,
mathematics, music and drawing, letters with accents, and Greek. The names
are Unicode's, in 122 languages for emoji and the commonest signs, and in
English for the rest. The 40 that were used last are on top.

What somebody has chosen comes first the next time. It is remembered in
`~/.local/share/omg/typing`, in files that nobody else may read, and stays
on the computer. The settings have a button to forget it. A private window of
the browser writes nothing there (`notes` in `files.omg`).

## How often is it right?

The text that is offered first, compared with what was meant, December
2026 (`tests/typing/measure.omg`; `samples.py` beside it finds the texts):

| | Texts | Right as a whole | Characters right |
| - | - | - | - |
| Chinese, a newspaper | 1,200 | 43 % | 86.4 % |
| Chinese, reviews in shops | 2,400 | 48 % | 87.8 % |
| Zhuyin, the help of LibreOffice for Taiwan | 1,199 | 69 % | 95.1 % |
| Zhuyin, texts of programs for Taiwan | 1,200 | 72 % | 94.9 % |
| Traditional by pinyin, the help of LibreOffice | 1,199 | 40 % | 85.2 % |
| Traditional by pinyin, texts of programs | 1,200 | 46 % | 85.7 % |
| Japanese, manual pages | 1,500 | 75 % | 97.3 % |
| Japanese, 205 lines that Mozc gets right | 205 | 74 % | |

A conversion took 1 to 3 milliseconds on a cloud machine. The texts are
pieces of 4 to 20 characters in Chinese and 7 to 30 in Japanese, without
anything before them, and programs said how they sound, which is not
always right either. For the texts of Taiwan our own words said it, so there
words that we do not know count for less than they should.

The Chinese sentence is a guess by how common each word is, with no
regard to which words stand together, so it takes a wrong one of two that
sound alike about once in eight characters; for single words the list has
the rest. Pairs of words from the project open-gram made it three points
better, but its licence would have applied to the file.

The tones make the difference: with them there are 1,330 syllables instead of
410. The words for Taiwan come from two lists. The one of McBopomofo alone had
94.3 and 93.9 % right by zhuyin, and 82.8 and 83.0 % by pinyin.

Vietnamese has nothing to guess. All 6,631 words of the dictionary
hunspell-vi were typed with their keys in three orders, in Telex and in VNI.
They come out as they should, but for the place of the tone in 70 (hoà, where
we write hòa), and for 16 at most that need other keys: `boong` is bông, and
`booong` boong. The engine of UniKey, which most people there use, does the
same with 98.6 % of 40,000 rows of random keys.

Nobody who writes these languages every day has tried them yet.

## How it works

| File | |
| ---- | - |
| [`methods.omg`](methods.omg) | What a method is, and which keyboard has which |
| [`hangul.omg`](hangul.omg) | Korean: nothing to look up, only how letters go together |
| [`vietnamese.omg`](vietnamese.omg) | Vietnamese: reads the keys of a word again after each, and knows what is a syllable |
| [`ethiopic.omg`](ethiopic.omg), [`tamil.omg`](tamil.omg) | Tables of keys, and which of them go together |
| [`pinyin.omg`](pinyin.omg) | Chinese: every way to cut the letters into syllables, and the cheapest row of words |
| [`zhuyin.omg`](zhuyin.omg) | Chinese by zhuyin: the same with syllables that are known, and a text that stays open |
| [`kana.omg`](kana.omg), [`romaji.omg`](romaji.omg) | Japanese: letters to syllables, the cheapest row of words, and its parts |
| [`files.omg`](files.omg) | Finds the words, and keeps the user's own; the Chinese and Japanese [voices](../speech/README.md) look theirs up with it |
| [`names.omg`](names.omg) | Emoji and signs, and what they are called; the [voice](../speech/README.md) asks it too |
| [`signs.omg`](signs.omg) | Looks for them by these names: a method for one sign |
| [`make_pinyin.omg`](make_pinyin.omg), [`make_zhuyin.omg`](make_zhuyin.omg), [`make_kana.omg`](make_kana.omg), [`make_signs.omg`](make_signs.omg) | Write the files in `data/`, and say from what and how |
| [`data/`](data/LICENSES.txt) | `pinyin.words` (1.3 MB, 130,000 words), `zhuyin.words` (2.3 MB, 198,000 words), `kana.words` (6.9 MB, 345,000 words) and `signs.words` (3.9 MB), and whose they are |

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

- Chinese is typed by its sound in Mandarin: nothing for Cantonese, and not by
  the look of a character (Cangjie, strokes). The traditional characters are
  those of Taiwan, also for Hong Kong, where a few are written another way
  (裏 for 裡).
- Japanese is typed in Latin letters only, not in the kana that are
  printed on the keys, and Korean only on Dubeolsik, without Hanja.
- Vietnamese has no switch for the other place of the tone (hoà), and a word
  that is written already cannot be given a tone.
- No guesses before a word is complete, and no words added by hand.
- Characters have the shapes that are usual in China, also in texts of Taiwan
  and Japan: there is one font for all of them.
- The list of signs has them in one row, not by kinds, and says no more
  than their names. People of two colours in one emoji cannot be chosen,
  only typed with `u+`. A page of the web does not hear of Ctrl+. while a
  field has the keyboard.
- Programs without the toolkit get what is on the keys. On other desktops
  programs of ours do not use the input methods of the desktop.

Tests: `tests/run.sh typing`
([`tests/typing/`](../../tests/typing/README.md)).
