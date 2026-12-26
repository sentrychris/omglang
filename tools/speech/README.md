# The voice

Reads aloud, in eighteen languages: Arabic (as in the news), Chinese
(Mandarin, as in China and as in Taiwan), Dutch, English, French, German, Hebrew, Hindi, Italian, Japanese,
Korean, Polish, Portuguese (as in Brazil), Russian, Spanish (as in America),
Turkish, Ukrainian and Vietnamese (as in Hanoi). It is what the
[screen reader](../desktop/reader/README.md) speaks with, and a command,
`omg-say`. It is written in OMG from the text to the sound wave, records
nothing of anybody, and needs few files beside the program: how Chinese and
Japanese words sound ([`data/`](data/), 6.4 MB), without which it does not speak
these two, and the names of emoji and rare signs
([`signs.words`](../typing/README.md#how-it-works)), without which it says
"picture", or nothing.

```sh
bin/omg --build tools/speech/say.omg omg-say
./omg-say "Dinner is ready."
./omg-say --pace 1.5 < letter.txt
./omg-say --wav dinner.wav "Dinner is ready."
./omg-say --language de "Das Essen ist fertig."
```

| Option | |
| ------ | - |
| `--language CODE` | `ar`, `de`, `en`, `es`, `fr`, `he`, `hi`, `it`, `ja`, `ko`, `nl`, `pl`, `pt`, `ru`, `tr`, `uk`, `vi`, `zh` or `zh-Hant` (`zh-TW` is the same); English unless said |
| `--pace N` | How fast, 0.5 to 4; 1 is about 160 words a minute |
| `--pitch N` | How high: the vibrations of the voice in a second, 60 to 250, 110 unless said |
| `--letters` | Spell it |
| `--wav FILE` | Write a sound file instead of playing it |

In a program:

```omg
import "tools/speech/speech.omg" as speech
alloc s := speech.begin("Hello. How are you?", {pace: 1.0, pitch: 110, language: "en"})
alloc part := speech.next(s)              # 16-bit samples, speech.RATE a second
loop part != none {
    # ... play them ...
    part := speech.next(s)
}
```

A phrase is made at a time, so a long text begins at once and can be
stopped anywhere. Words of another alphabet in a text are read by the voice that
knows it: Привет, मेनू, 메뉴, 菜单, メニュー, ملفات and קבצים in an English text, and
English words in a text in Arabic, Hebrew, Hindi, Korean, Vietnamese, Chinese or
Japanese.

## How it works

| File | |
| ---- | - |
| [`text.omg`](text.omg) | From what is written to words: numbers, times, sizes, dates, names of files, signs, short forms. What differs from language to language it asks the tongue |
| [`tongues.omg`](tongues.omg), [`tongues/`](tongues/) | The languages, a file for each: how a word is said, numbers in words, the names of signs, units and short forms |
| [`english.omg`](english.omg), [`endings.omg`](endings.omg) | How an English word is said: whether it is known, or is a known one with an ending, or two known ones; else by rules |
| [`english_data.omg`](english_data.omg) | The words that do not follow the rules, and the rules. [`make_english.omg`](make_english.omg) learns both from the CMU Pronouncing Dictionary, and says how |
| [`sounds.omg`](sounds.omg) | The 39 sounds of English, a character for each |
| [`phones.omg`](phones.omg), [`mouths.omg`](mouths.omg) | What each sound is made of, in English and in the others. Only numbers: these are the files to change to make it sound better |
| [`tune.omg`](tune.omg) | How long each sound lasts, how the mouth moves from one to the next, and the melody of a sentence |
| [`synth.omg`](synth.omg) | From that to a wave: a buzz and noise that go through resonators, as through a throat and a mouth |
| [`speech.omg`](speech.omg), [`say.omg`](say.omg) | All of it together; the command |

It is the kind of voice that talking computers had in the 1980s (a
formant synthesizer, after Dennis Klatt's papers), and it sounds like
one. What speaks for it is that it is small, answers at once, and can be
made as fast as the listener likes, which people who use a screen reader
all day do.

### Languages

English spelling says little about how a word sounds, so there it is a
list of words with rules for the rest. Most others are the other way
round, rules with a list of what breaks them:

| | What the file of the language knows |
| - | - |
| Spanish, Polish, Turkish | The spelling says it all, but for words from abroad and a few that are not strong where they should be |
| Italian, Portuguese | The same, and which syllable is strong, by endings and a list |
| French | About 400 rules, tried in order, and words that lend their last letter to the next one |
| German, Dutch | How to take words apart: `Dateiname` is `Datei` and `Name` |
| Hindi | Where the short a that is written nowhere is not said either |
| Korean | What letters make of each other (`국물` is gungmul), and words where the spelling does not tell |
| Vietnamese | The spelling says it all, and the tone; what cannot be a syllable is English |
| Chinese | How 21,000 signs and 72,000 words are read, with their tones ([`chinese.omg`](tongues/chinese.omg)), and how tones change beside each other. A row of signs is cut into words by how common those are |
| Chinese of Taiwan | The same with 74,000 words in its own signs, and some that sound different there: 垃圾 is lèsè, 企業 qìyè ([`taiwan.omg`](tongues/taiwan.omg)). Signs of China are read by the other voice, and the other way round, whatever the text says it is |
| Japanese | 143,000 texts with their sound, for half of them where the voice falls ([`japanese.omg`](tongues/japanese.omg)), and what can follow what; how endings, particles and things that are counted change that |
| Russian, Ukrainian | Which vowel is strong, for about 5,000 and 3,000 words and beginnings of words ([`russian.omg`](tongues/russian.omg), [`ukrainian.omg`](tongues/ukrainian.omg)): nothing in the spelling tells. An accent that is written (`за́мок`) is obeyed |
| Arabic, Hebrew | Most vowels are not written. About 2,300 and 2,600 words with theirs ([`ar_words.omg`](tongues/ar_words.omg), [`he_words.omg`](tongues/he_words.omg)), what is written together with them in front and behind ("and in his files" is one word), and the forms that words have, by which the others are guessed. Vowels that are written are obeyed |

[`rules.omg`](tongues/rules.omg) says how the rules are written,
[`shared.omg`](tongues/shared.omg) what a new language has to have, and
[`counted.omg`](tongues/counted.omg) is about numbers beside nouns and in
dates ("eine Stunde", "две минуты", "am dritten Mai"). A new language also
needs its tests: [`tests/speech/README.md`](../../tests/speech/README.md).

These lists and rules were written for this voice, by Claude. What is in
[`data/`](data/) comes from others: [`make_chinese.omg`](make_chinese.omg),
[`make_taiwan.omg`](make_taiwan.omg) and [`make_japanese.omg`](make_japanese.omg) make it, and
[`LICENSES.txt`](data/LICENSES.txt) says whose it is. Nobody who grew up with
one of these languages has listened to the voice yet.

In Chinese and Vietnamese another tone is another word, in Japanese the voice
is high or low on each beat. There a sound carries its tone (`a^2`), and
`tones` in `tune.omg` makes the melody of them.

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

- An Arabic or Hebrew word that is not in the lists is often said with wrong
  vowels, and one that can be read in several ways (`ספר` is a book, a barber
  or "he told") is always said the same way. The endings of cases in Arabic
  are left out, as most people do who read aloud.
- Of a text in letters that no voice here knows, only their name is said:
  "Greek text".
- A Chinese sign that is read in several ways (行, 长) is right in words that are
  known, and else as it is read most often. There is no Cantonese: texts of Hong
  Kong are read in Mandarin. Chinese signs in a text of another
  language are taken for Japanese only with kana between them.
- A word from another language in the same letters ("Download" in a French
  text) is read by the rules of the text, but for some that are common on
  computers.
- Words that are written alike and said differently (read, live, close)
  are said one way, whatever the sentence is about.
- One voice, a man's; `pitch` makes it higher, but no woman's or child's.

Tests: `tests/run.sh speech`.
