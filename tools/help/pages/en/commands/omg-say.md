# omg-say

Reads a text aloud, in English or in fifteen other languages.

    omg-say [OPTION]... [TEXT]...

Without a text it reads what comes in.

- `--language CODE`: `de` German, `en` English, `es` Spanish, `fr` French, `hi`
  Hindi, `it` Italian, `ja` Japanese, `ko` Korean, `nl` Dutch, `pl` Polish, `pt`
  Portuguese, `ru` Russian, `tr` Turkish, `uk` Ukrainian, `vi` Vietnamese, `zh`
  Chinese; English unless said
- `--pace N`: how fast; 1 is usual, 2 twice as fast
- `--pitch N`: how high, in vibrations a second; 110 is usual
- `--letters`: letter by letter
- `--wav FILE`: writes the sound to a file, and plays nothing

## Examples

    omg-say "Dinner is ready."
    omg-say --pace 1.5 < letter.txt
    omg-say --language de "Das Essen ist fertig."
    make; omg-say "Finished."

The same voice reads the screen, see
[Seeing, hearing and hands](../guides/access.md).
