# Pictures on the way to the screen

Measured on 2026-12-29 for G31. Four days earlier
[a screen of 3840x2160](2026-12-25-fine-screens.md) had turned out to be too
much for films and games in a window of that size.

## How

[`benchmarks/desktop/run.sh`](../../benchmarks/desktop/run.sh), on a virtual
machine with four processors and Linux, no graphics card. A program built with
the toolkit fills the screen of `omg-desktop` and shows whole pictures as fast
as the server takes them, for three seconds. The server writes the screen
into a file in memory. Each number is the best of three runs, and the two
versions took turns.

- *Straight*: pixels that are ready, as from a film.
- *Drawn*: the program changes the picture of its window, which then goes to
  the server as a whole.

The numbers of 25 December are not comparable: that server showed its picture
nowhere, and the program did not wait for it.

## What came out

| Whole pictures in a second | Before | Pictures as bytes |
| --- | --- | --- |
| 1920x1080, straight | 118 | 263 |
| 1920x1080, drawn | 41 | 210 |
| 3840x2160, straight | 21 | 39 |
| 3840x2160, drawn | 7.4 | 34 |

What one picture costs at 3840x2160, in ms of processor time:

| | Before | Pictures as bytes |
| --- | --- | --- |
| The program, straight | 10.3 | 8.4 |
| The program, drawn | 91.7 | 11.9 |
| The server | 47.6 to 54.3 | 24.9 to 25.7 |

What changed:

- Pictures were lists with one number for each pixel. Each had to be made into
  four bytes on the way to the server. Now they are those bytes from the
  start, and a part of a picture is sent without two more lists.
- The server reads from its programs in pieces of 64 KiB in place of 256, and
  writes to the screen in such pieces. They fit into the processor's cache.
- Only the columns that changed go to the screen, when they are less than half
  of its width. Not measured: that matters where the memory of the screen is
  slow, on real hardware.

Drawing itself, in microseconds, the best of four rounds that took turns:

| | Before | Pictures as bytes |
| --- | --- | --- |
| Fill 1920x1080 | 2125 | 360 |
| Fill 24x24 | 0.6 | 0.3 |
| Fill 1920x1080 with a colour that is seen through | 9596 | 7080 |
| Put a picture of 800x600 into another | 889 | 167 |
| A rectangle of 300x100 with round corners | 32 | 10 |
| A line of 77 letters | 24 | 32 |
| A round shape, 180 across | 63 | 99 |
| A picture with a clear edge, 300x300 | 485 | 575 |
| A gradient, 600x400 | 1453 | 1841 |

The last four are loops over single pixels, and those became slower: three
stores in place of one, because the compiler cannot be certain that what comes
out of a dict is a byte list. In a window that costs less than what is won:
sixty lines of text take half a millisecond more to draw, and the picture gets
to the server 18 ms sooner at 1920x1080.

## What follows

A picture of 3840x2160 has 33 MB, and the server still spends 25 ms on it. It
comes through a socket, goes into a list of what was received, from there into
the picture of the window, into that of the screen, and then into the memory of
the graphics card. Memory that both see (MIT-SHM) saves the first two.
