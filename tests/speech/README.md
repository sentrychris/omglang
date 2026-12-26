# The tests of the voice

`tests/speech.sh` builds and runs `speech_test.omg`, which tests
[`tools/speech/`](../../tools/speech/README.md), and tries the command
`omg-say`.

| File | What it is | Where it came from |
| ---- | ---------- | ------------------ |
| `words.txt` | 800 words and how they are said: 400 common ones, of which all must be right, and 400 rare ones, of which enough must be | the CMU Pronouncing Dictionary and the word lists of SCOWL; `make_words.py` picks them at random |
| `texts.txt` | numbers, times, sizes, names of files and signs, and the words that they are read as | written by hand |
| `tongues/CODE.txt` | the other languages, one line for each thing: see below | written by hand, with grammars and dictionaries in mind |
| `hear/CODE-1.txt`, `hear/CODE-2.txt` | sentences for `hear.py`, see below | English: two thirds are from the lists that the IEEE published in 1969 for judging how well speech is understood ("Harvard sentences"), the others are what a screen reader says. The other languages: written by hand, plain sentences and what a screen reader says |

A line in `tongues/CODE.txt` says one of two things:

```
Straße: S t R 'a: s @          the word on the left has these sounds
3 Dateien = drei Dateien       both are said alike
```

The sounds are named as in [`mouths.omg`](../../tools/speech/mouths.omg);
`'` stands before the vowel that is stressed, `^2` behind one says its tone
(`tones` in the file of the language). In `ja.txt` the right side of a `=`
is how it sounds in hiragana, and behind which beat the voice falls:
`3本 = さんぼん/1`.

What comes out must also be sound: neither silent nor so loud that it is
cut off, longer at a slower pace, with its pitch where it was asked for,
and made in time, also for texts made of anything.

## Is it understood?

A test cannot tell. `hear.py` has two programs that write down speech
listen to the voice, and counts the words that they get wrong. It is not
part of the suite, because it needs both of them and their models:

```sh
pip install numpy scipy faster-whisper vosk
bin/omg --build tools/speech/say.omg omg-say
python3 tests/speech/hear.py tests/speech/hear/en-1.txt ./omg-say --wav {}
python3 tests/speech/hear.py --language de tests/speech/hear/de-1.txt ./omg-say --language de --wav {}
```

`{}` is where the name of the file goes that is to be written; the
sentence comes last. `--vosk DIR` is the model for vosk, which has to be
fetched by hand (`vosk-model-small-en-us-0.15`); without it only whisper
listens.

### English

On 2026-12-25, words that were written down wrongly. The numbers in
`phones.omg` were tuned on `en-1.txt` (and on single words) with
whisper; `en-2.txt` was only used to look:

| | Words a minute | `en-1.txt`: whisper, vosk | `en-2.txt`: whisper, vosk |
| - | - | - | - |
| omg-say | 153 to 157 | 12 and 56 of 226 | 12 and 52 of 212 |
| espeak-ng 1.51, `-s 160` | 167 to 169 | 43 and 108 | 31 and 84 |
| omg-say `--pace 2` | 314 | | 67 and 125 |
| omg-say `--pace 3` | 464 | | 152 and 194 |
| espeak-ng, `-s 320` | 370 | | 123 and 171 |

### The other languages

On 2026-12-26, words that were written down wrongly (signs in Chinese and
Japanese), by whisper (`small`) and, where a second number stands, by
vosk. Each file has 20 or 25 sentences. espeak-ng 1.51 with `-s 160` read
the same ones.

| | `CODE-1.txt`: omg-say | espeak-ng | `CODE-2.txt`: omg-say | espeak-ng |
| - | - | - | - | - |
| Arabic | 62 % | 89 % | 78 % | 88 % |
| Chinese | 33 %, 39 % | - | 30 %, 45 % | - |
| Dutch | 25 % | 36 % | 21 % | 38 % |
| French | 9 % | 46 % | 9 % | 58 % |
| German | 6 % | 11 % | 3 % | 16 % |
| Hebrew | 61 % | 98 % | 55 % | 99 % |
| Hindi | 80 %, 32 % | 83 %, 32 % | 80 %, 29 % | 83 %, 39 % |
| Italian | 20 % | 18 % | 9 % | 19 % |
| Japanese | 12 %, 36 % | - | 9 %, 36 % | - |
| Korean | 39 % | 86 % | 42 % | 91 % |
| Polish | 27 % | 41 % | 8 % | 48 % |
| Portuguese | 27 % | 59 % | 29 % | 57 % |
| Russian | 14 % | 51 % | 33 % | 57 % |
| Spanish | 7 % | 9 % | 4 % | 8 % |
| Turkish | 53 % | 54 % | 54 % | 55 % |
| Ukrainian | 34 % | 83 % | 37 % | 82 % |
| Vietnamese | 56 %, 80 % | 83 %, 94 % | 56 %, 81 % | 84 %, 91 % |

- `CODE-1.txt` was listened to while the sounds were tuned, so its
  numbers flatter us; `CODE-2.txt` was only used to look. Dutch, French,
  German, Italian, Polish, Portuguese, Russian, Spanish, Turkish and
  Ukrainian were tuned with a program that writes down single sounds, Arabic
  and Chinese only in their consonants. In Hebrew that made nothing better,
  so it was left out. The sounds of Hindi, Japanese, Korean and Vietnamese
  were set by hand.
- Numbers of two languages say little beside each other: the programs
  know some languages much better than others. Of Hindi whisper gets four
  words of five wrong, whoever speaks, and vosk one of three. The model of vosk
  for Korean understood neither voice, not a word, and is not in the table.
- espeak-ng, as Ubuntu packs it, reads hardly any Chinese characters, neither
  in Chinese nor in Japanese, so there is nothing to compare. In Hebrew it
  leaves out the vowels that are not written.
- Arabic, Hebrew, Hindi, Turkish and Vietnamese are understood badly by
  these programs. Whether people understand them has to be asked of people.

Two programs are not people. They have learnt from recordings of people
who speak at a usual speed, so what they make of a fast voice says little
about somebody who listens to one every day; and a number that suits
them need not sound better.
