# Beside other emulators

These programs play a game with random buttons in `tools/gb` and in SameBoy (Game Boy,
Color) or mGBA (Advance), with the same buttons at the same clocks, and compare the
pictures dot by dot. They are not part of `tests/run.sh`, because they need the other
emulators and games. What came out is in
[`tools/gb/ACCURACY.md`](../../../tools/gb/ACCURACY.md).

| File | What it does |
| ---- | ------------ |
| `play.omg` | plays in our cores and writes the pictures |
| `sameboy.c`, `mgba.c` | the same in the other emulators |
| `near.c` | looks for each of our pictures in theirs, also some pictures earlier or later |
| `run.sh` | builds all of that and plays many games, several at a time |

You need the source of [SameBoy](https://github.com/LIJI32/SameBoy) (1.0.1 was used) with its start
programs built (`make bootroms`, which needs RGBDS), and the package `libmgba-dev` (0.10.2
was used). For games take free ones, such as those of the
[Homebrew Hub](https://hh.gbdev.io/), and never commit any before you have read its licence.

```sh
export SAMEBOY=path/to/SameBoy OUT=/dev/shm/beside
tests/gb/beside/run.sh 11 780 60 0 games/*.gb       # buttons 11, 780 pictures, every 60th
tests/gb/beside/run.sh 5 1800 60 0 games/*.gba
tests/gb/beside/run.sh 5 1800 1 12 games/some.gba   # every picture, up to 12 earlier or later
```

`SAME 13 of 13` is what to hope for. `DIFF 21 of 30 21-29(26723 at 21)` says that 21 of 30
pictures are the same, that the pictures 21 to 29 are not, and that 21 is the worst with 26,723
dots. With `KEEP=1` the pictures stay in `OUT`.

When a game differs, find the first picture where it does (EVERY 1), and look at it before
anything else. Most Advance games part because one emulator needs a picture more to load
something, and the game then draws other random numbers. A Game Boy game that parts is worth a
trace of both processors: the reasons that are not faults of ours are in `ACCURACY.md`.
Where SameBoy or mGBA and a test that was measured on consoles say different things, the
console is right.
