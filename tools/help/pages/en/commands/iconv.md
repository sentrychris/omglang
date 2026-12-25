# iconv

Writes a text in another character set. Texts that were written long ago, or
on other systems, show wrong letters without that.

    iconv -f FROM -t TO [OPTIONS] [FILE]...

- `-f SET`: what the text is written in, such as `CP1252`, `ISO-8859-15`, `CP437`
  or `SHIFT_JIS`; UTF-8 without it
- `-t SET`: what it is to become; UTF-8 without it. `//TRANSLIT` behind it writes
  something like a letter that is missing there, `//IGNORE` leaves it out
- `-l`: lists what it knows, about 60 of them
- `-c`: leaves out what cannot be written
- `-o FILE`: writes into this file
- `-s`: does not complain

## Examples

    iconv -f CP1252 letter.txt > letter-new.txt
    iconv -t ASCII//TRANSLIT names

[file](file.md) often says which one a text is in.
