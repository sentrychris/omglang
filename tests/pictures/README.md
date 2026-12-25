# Tests of the picture viewer

`tests/pictures.sh` builds and runs `pictures_test.omg`, which tests
[`tools/apps/pictures/`](../../tools/apps/pictures/README.md) without a
window, as the [toolkit's tests](../ui/README.md) do.

- **Scaling and turning.** Pixels at nine sizes, solid and see-through,
  are compared with what comes out when each is worked out with
  fractions, and may be 1.6 of 255 off. Parts drawn one by one have to
  make the same picture as all of it at once. The eight ways to turn and
  mirror a picture are compared with moving one pixel at a time.
- **Reading.** The test program is its own helper, as the viewer is. It
  reads PNG, JPEG, GIF and WebP files, a photo with a camera's block of
  information that the test writes itself (in both orders of bytes, and in
  a JPEG as well as in a WebP), 1,200 damaged versions of it, files that are no pictures, too large or cut
  short, and has helpers that die or talk nonsense.
- **The window**, with the keys and the mouse of a user. Each pixel of
  the test's pictures says by its colour where in the picture it is, so
  the test can tell what is seen at a place of the window.
- **Somebody who presses anything**, 1,200 times, in a folder in which
  pictures change meanwhile. Every fifth time the window is compared with
  one that is drawn anew. For a longer hunt:

  ```sh
  bin/omg --build tests/pictures/pictures_test.omg pictures_test
  OMG_FONTS=tools/draw/fonts ./pictures_test FOLDER --random SEED STEPS
  ```

  Where omg builds through C, the suite builds without optimisation and
  passes `--quick`, which makes that 150 times.
- **The program itself**, on a display (Windows, or Linux with Xvfb): it
  opens its window and goes on running.

How long a picture takes on your machine: `./pictures_test FOLDER --speed
photo.jpg`. The files `tests/browser/pages/*.png`, `*.jpg` and
`tests/draw/film.gif` and `tests/draw/webp/` are used as well; where they come from is told in
the READMEs there. Animated GIFs, PNG files and the packing in them are
tested with the drawing library, in [`tests/draw/`](../draw/README.md).
