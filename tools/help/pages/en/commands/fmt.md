# fmt

Fills paragraphs: breaks lines that are too long and joins those that are
too short. Empty lines and how far a paragraph is moved in stay as they
are.

    fmt [OPTIONS] [FILE]...

- `-w WIDTH`: lines have at most so many letters, 75 without it; `-60` is short
  for `-w 60`
- `-g WIDTH`: how long it likes them best
- `-s`: only breaks long lines
- `-u`: one blank between words, two after a sentence
- `-c`: the first two lines say how far the others are moved in
- `-t`: the same, but the second line has to differ from the first
- `-p BEGINNING`: only lines that begin so, such as `#`, and puts it back

See also [fold](fold.md), which breaks lines anywhere.
