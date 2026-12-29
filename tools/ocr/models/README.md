# Networks that read

Each file knows the letters of one language, or of all languages with one
script: `eng` English, `deu` German, `fra` French, `spa` Spanish, `por`
Portuguese, `ita` Italian, `nld` Dutch, `pol` Polish, `tur` Turkish, `vie`
Vietnamese, `rus` Russian, `ukr` Ukrainian, `ell` Greek, `ara` Arabic, `heb`
Hebrew, `hin` Hindi, `jpn` Japanese, `kor` Korean, `HanS` and `HanT` the
Chinese of China and of Taiwan; `Latin` and `Cyrillic` are for the other
languages with these letters.

They come from [Tesseract](https://github.com/tesseract-ocr/tesseract), the
free program that reads scans: they are the files of
[tessdata_fast](https://github.com/tesseract-ocr/tessdata_fast) 4.1.0,
Copyright 1988-1995 Hewlett Packard Company and 2006-2022 Google Inc., made
by Ray Smith and others at Google from texts in thousands of fonts. Their licence is the
[Apache License 2.0](LICENSE.txt).

**What was changed:** [`make_models.omg`](../make_models.omg) has left out the
lists of words, which are about half of a file. The networks themselves are
what they were, byte for byte, and Tesseract can read these files too.

[Decision 66](../../../docs/adr/0066-reading-scans.md) says why these and not our own.
