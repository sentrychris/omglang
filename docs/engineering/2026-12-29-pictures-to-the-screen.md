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

On the same day the language got a type for byte lists, `Bytes` (L49). With it the compiler is
certain, and those loops were written again. Another measurement, so with other numbers,
the best of seven rounds in microseconds:

| | Before | Pictures as bytes | And with the type |
| --- | --- | --- | --- |
| Fill 1920x1080 | 2153 | 365 | 369 |
| Fill 1920x1080 with a colour that is seen through | 8532 | 7272 | 3518 |
| Put a picture of 800x600 into another | 900 | 174 | 171 |
| A rectangle of 300x100 with round corners | 33 | 9.9 | 9.4 |
| A line of 77 letters | 25 | 32 | 33 |
| A round shape, 180 across | 65 | 104 | 87 |
| A picture with a clear edge, 300x300 | 473 | 606 | 450 |
| A gradient, 600x400 | 1837 | 2131 | 1558 |

Text and round shapes are still slower than they were: most of their pixels are neither
empty nor full, and mixing one takes three loads and three stores where a number took one of each.
The machine is not quiet; differences of a tenth say nothing.

## Shared memory

A picture of 3840x2160 has 33 MB, and the server still spent 25 ms on it. It came
through a socket, went into a list of what was received, and from there into the
picture of the window, into that of the screen, and then into the memory of the
graphics card. Memory that both see (MIT-SHM,
[ADR 47](../adr/0047-pictures-in-shared-memory.md)) saves the first two. The same
measurement again, the versions with and without it taking turns:

| Whole pictures in a second | Through the socket | In shared memory |
| --- | --- | --- |
| 1920x1080, straight | 319 | 487 |
| 1920x1080, drawn | 236 | 573 |
| 3840x2160, straight | 41 | 44 |
| 3840x2160, drawn | 35 | 50 |

What one picture costs at 3840x2160, in ms of processor time:

| | Through the socket | In shared memory |
| --- | --- | --- |
| The program, straight | 7.9 to 8.2 | 5.4 to 5.5 |
| The program, drawn | 11.4 to 11.7 | 3.8 |
| The server | 24.1 to 25.8 | 16.2 to 18.6 |

## A film

[`benchmarks/desktop/film.omg`](../../benchmarks/desktop/film.omg) is the film player as it
is, on all of the screen, and counts the pictures that were shown in four or six seconds. The
films are test pictures from ffmpeg (`testsrc2`, H.264), without sound. The decoder, the
window and the server share the four processors.

Pictures shown in a second at 3840x2160, the best of three runs (two for the last two films),
the three versions taking turns:

| Film | Before all of this | Pictures as bytes | And shared memory, and help |
| --- | --- | --- | --- |
| 1920x1080, 24 a second | 9.5 | 12 | 24, all of them |
| 1920x1080, 30 a second | 9.7 | 13 | 30, all of them |
| 1920x1080, 60 a second | 9.8 | 12 | 25 |
| 3840x2160, 24 a second | 10 | 13 | 16 |

On a screen of 1920x1080 all pictures of the first two were shown before, too.

Shared memory alone was not enough: the film with 24 pictures still showed 13 a second. Each
one has to be enlarged and to get the colours of a screen, and that took
one processor 42 ms at 3840x2160. Two things changed:

- A picture that is shown exactly twice as large has a loop of its own. It works out the
  colours of each row once, not for every row of the screen: 24 ms in place of 42.
- Up to three more processes do part of the rows ([painters.omg](../../tools/apps/films/painters.omg)).

## Films larger than HD (G59)

Measured later the same day, on the same kind of machine. Two copies less for each picture:

- A window with two spare pictures lends the server one. The server puts the screen together from
  the program's memory, where it had made a copy first, and leaves out a picture when a newer
  one has come already.
- The process that decodes writes large pictures into memory that the helpers read as well. They
  went through a pipe before, 12 MB for each of 3840x2160.

Pictures shown in a second, the best of two or three runs, the versions taking turns:

| Film | Screen | Before | Now |
| --- | --- | --- | --- |
| 3840x2160, 24 a second | 3840x2160 | 17 | 23, all but a few |
| 3840x2160, 24 a second | 1920x1080 | 16 | 24, all of them |
| 1920x1080, 60 a second | 3840x2160 | 29 | 34 |
| 1920x1080, 60 a second | 1920x1080 | 59 | 60, all of them |

What a picture costs at 3840x2160, in ms of processor time: the program 18 to 27 before and 10 to 11
now, the server 19 to 21 before and 8 to 9 now.

## Late all the time

The best of a few runs hides how far they lie apart: the first film above showed between 50 and 96 of 96
pictures in four seconds on a screen of 1920x1080. When one run shows half as many as the next, the
decoder was not too slow. It made 24 pictures a second, but was 200 to 330 ms late with all of them, for as long as
the film went on. They came four at a time, all late, and the window rightly shows only the last of those.

- With helpers a picture needs some 300 ms from its packet to the window, although one comes every
  40. The decoder left out what was too late when its packet was given to a helper. None was, then. Now it
  looks at how late the last four came out, and leaves out the next one that no other needs, until that is
  made up for.
- A film began when its first picture was there, with none behind it. Now the clock waits until there are
  three more, or for 300 ms.
- At exactly half the size each pixel has a colour of its own. A loop for that takes 11 ms for a
  picture of 3840x2160 on one processor, in place of 19.

Pictures shown of all in four seconds, the mean of four runs (six in the second line), taking turns:

| Film | Screen | Before | Now |
| --- | --- | --- | --- |
| 3840x2160, 24 a second | 1920x1080 | 74 of 97 (50 to 96) | 91 of 97 (75 to 97) |
| 3840x2160, 24 a second | 3840x2160 | 66 of 97 (52 to 84) | 78 of 97 (65 to 91) |
| 3840x2160, 60 a second | 1920x1080 | 72 of 221 | 77 of 214 |
| 1920x1080, 60 a second | 3840x2160 | 133 of 241 | 135 of 241 |

The last two are too much for four processors either way, and the difference is within what runs differ by.
`test_late` in [`films_test.omg`](../../tests/films/films_test.omg) has a decoder made for the purpose that shows the same
without a clock: one that is a fifth too slow was up to 472 ms late, and is now at most 136 ms, with 48 pictures of 400 left out
in place of 41.

## What follows

- A film with 60 pictures a second still loses half of them at 3840x2160. The decoder, the
  helpers and the server share four processors, and each picture has 32 MB when it is shown.
- Programs that open their window with `window_open`, without the toolkit, still send
  their pictures through the socket.
- Nobody has seen any of this on a real screen of that size.
