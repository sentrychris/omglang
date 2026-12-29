# OMG Pictures

Shows PNG, JPEG, GIF, WebP and AVIF files, one after another.

```sh
bin/omg --build tools/apps/pictures/pictures.omg omg-pictures
./omg-pictures                        # the folder you are in; at home, Pictures in it
./omg-pictures photos                 # a folder
./omg-pictures photos/cat.jpg         # one picture, and those beside it
./omg-pictures one.png two.gif        # only these
./omg-pictures --slides photos        # begin with a slide show
```

- **From one to the next** with the arrows, the buttons at the bottom or
  the small pictures. The next one is read while you look at this one,
  so it is there at once. Pictures that are added to the folder, change
  or go away do so in the window as well.
- **Larger and smaller** with the wheel, which keeps what is under the
  pointer where it is, with `+` and `-`, or with two clicks. `0` shows
  all of it and `1` its own size. A picture that is larger than the
  window is moved with the mouse or the arrows.
- **Turned** with `R` and `L`, mirrored with `M`. This does not change
  the file. Photos stand upright from the start when the camera wrote
  down how it was held.
- **Print...** (Ctrl+P) opens the [window for that](../../print/README.md) with the
  picture as it is seen.
- **Save a copy** (Ctrl+S) writes a PNG file of the picture as it is
  turned.
- **Animated GIFs** move, as fast and as often as they say.
- **Information** (`I`): the size, the file, what the camera wrote into a
  photo, and the colour of the pixel under the pointer.
- **Slide show** (F5) and **only the picture** (F11), both on black.
  Escape ends them.

Squares behind a picture mean that it can be seen through there.

## Photos of iPhones (HEIC)

iPhones and some other cameras write HEIC files. The pictures in them
are compressed with H.265, which is covered by patents that are
licensed ([what is known of them](../../../docs/10-video.md#patents)), so
neither this program nor OMG OS comes with what unpacks them. It is a
program of its own, and the viewer uses it when it finds it beside itself
or in `PATH`:

```sh
bin/omg --build tools/apps/pictures/heic.omg omg-pictures-heic
```

Without it the viewer names these photos and says what the camera wrote,
but does not show them. With it they are turned, cut and laid on each
other as the file says, and their colours, which are often those of
Display P3, are made fit for a usual screen. A photo of twelve million
pixels takes 0.7 seconds. Not shown are photos in 4:2:2, which some
cameras of Sony write, or in 4:4:4, and more than 50 million
pixels. Of a series the first one is shown.

## How it works

A photo of twelve million pixels takes a second or two to unpack. The
program starts itself again to do that, and gets the pixels through a
pipe: the window goes on working, a picture that is not wanted any more
is given up at once, and a file that takes too much memory does not end
the program. The same way another process makes the PNG files.

Together with a picture come its halves: a half, a quarter, an eighth of
its size. What the window shows is made from the smallest one that is
large enough, in squares of 256 pixels that are kept while the picture
is moved. Every new pixel is the average of all that it covers. If that
takes more than 40 ms, the rest is drawn roughly first and made smooth
right after.

Built, on one core of a shared cloud machine (December 2026), for a JPEG
of 4000 x 3000 pixels: 2.0 seconds to read it, and 20 to 60 ms to draw a
window of 1000 x 640 at any size.

## Limits

- No BMP, TIFF or SVG files, and no more than 40 million pixels, 50 million in AVIF files.
- An animated WebP shows its first picture only, and an AVIF file with a film the one that stands for it.
- Colours are shown as they are in the file: profiles are not looked at,
  except in AVIF and HEIC files.
- JPEG files are only read. Copies are PNG files, which are larger for
  photos.
- "Only the picture" fills the window, not the screen. The window can be
  made as large as the screen first.
- It does not delete files.
- Building it through C gives a program that cannot open a window yet.

## Files

| File | |
| ---- | - |
| [`pictures.omg`](pictures.omg) | the program |
| [`read.omg`](read.omg) | what a file says about its picture, and the process that unpacks it |
| [`look.omg`](look.omg) | parts of a picture at any size, turned and mirrored |
| [`view.omg`](view.omg) | the widget that shows a picture, and the row of small ones |
| [`pages.omg`](pages.omg) | the window |

Tests: `tests/run.sh pictures` ([`tests/pictures/`](../../../tests/pictures/README.md)).
