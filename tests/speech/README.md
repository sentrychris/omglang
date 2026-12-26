# The tests of the voice

`tests/speech.sh` builds and runs `speech_test.omg`, which tests
[`tools/speech/`](../../tools/speech/README.md), and tries the command
`omg-say`.

| File | What it is | Where it came from |
| ---- | ---------- | ------------------ |
| `words.txt` | 800 words and how they are said: 400 common ones, of which all must be right, and 400 rare ones, of which enough must be | the CMU Pronouncing Dictionary and the word lists of SCOWL; `make_words.py` picks them at random |
| `texts.txt` | numbers, times, sizes, names of files and signs, and the words that they are read as | written by hand |
| `hear-1.txt`, `hear-2.txt` | sentences for `hear.py`, see below | two thirds are from the lists that the IEEE published in 1969 for judging how well speech is understood ("Harvard sentences"); the others are what a screen reader says |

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

Two programs are not people. They have learnt from recordings of people
who speak at a usual speed, so what they make of a fast voice says little
about somebody who listens to one every day; and a number that suits
them need not sound better.
