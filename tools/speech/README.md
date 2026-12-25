# The voice

Reads English aloud. It is what the
[screen reader](../desktop/reader/README.md) speaks with, and a command,
`omg-say`. It is written in OMG from the text to the sound wave, records
nothing of anybody, and needs no files beside the program, but for the
names of emoji and rare signs ([`signs.words`](../typing/README.md#how-it-works)):
without that file it says "picture", or nothing.

```sh
bin/omg --build tools/speech/say.omg omg-say
./omg-say "Dinner is ready."
./omg-say --pace 1.5 < letter.txt
./omg-say --wav dinner.wav "Dinner is ready."
```

| Option | |
| ------ | - |
| `--pace N` | How fast, 0.5 to 4; 1 is about 160 words a minute |
| `--pitch N` | How high: the vibrations of the voice in a second, 60 to 250, 110 unless said |
| `--letters` | Spell it |
| `--wav FILE` | Write a sound file instead of playing it |

In a program:

```omg
import "tools/speech/speech.omg" as speech
alloc s := speech.begin("Hello. How are you?", {pace: 1.0, pitch: 110})
alloc part := speech.next(s)              # 16-bit samples, speech.RATE a second
loop part != none {
    # ... play them ...
    part := speech.next(s)
}
```

A phrase is made at a time, so a long text begins at once and can be
stopped anywhere.

## How it works

| File | |
| ---- | - |
| [`text.omg`](text.omg) | From what is written to words: numbers, times, sizes, names of files, signs, short forms |
| [`english.omg`](english.omg), [`endings.omg`](endings.omg) | How a word is said: whether it is known, or is a known one with an ending, or two known ones; else by rules |
| [`english_data.omg`](english_data.omg) | The words that do not follow the rules, and the rules. [`make_english.omg`](make_english.omg) learns both from the CMU Pronouncing Dictionary, and says how |
| [`sounds.omg`](sounds.omg) | The 39 sounds of English, a character for each |
| [`phones.omg`](phones.omg) | What each sound is made of. Only numbers: this is the file to change to make it sound better |
| [`tune.omg`](tune.omg) | How long each sound lasts, how the mouth moves from one to the next, and the melody of a sentence |
| [`synth.omg`](synth.omg) | From that to a wave: a buzz and noise that go through resonators, as through a throat and a mouth |
| [`speech.omg`](speech.omg), [`say.omg`](say.omg) | All of it together; the command |

It is the kind of voice that talking computers had in the 1980s (a
formant synthesizer, after Dennis Klatt's papers), and it sounds like
one. What speaks for it is that it is small, answers at once, and can be
made as fast as the listener likes, which people who use a screen reader
all day do.

## How good it is

- Of the 42,493 words that SCOWL counts as common and that the
  dictionary has, 42,487 are said as the dictionary says them. The other
  six are said another way on purpose.
- Of 400 rarer ones 178 are right by the rules alone, and 222 when
  mistakes in the stress are not counted.
- Of whole sentences a program that writes down speech (whisper) got 24
  of 438 words wrong, and another (vosk) 108. With espeak-ng, a free
  voice of the same kind that many screen readers use, these were 74 and
  192. [`tests/speech/README.md`](../../tests/speech/README.md) says how
  that was measured. Nobody has been asked who listens to such a voice
  every day.

## Limits

- English only, as it is said in the United States. Other letters than
  Latin ones are named, or left out.
- Words that are written alike and said differently (read, live, close)
  are said one way, whatever the sentence is about.
- One voice, a man's; `pitch` makes it higher, but no woman's or child's.

Tests: `tests/run.sh speech`.
