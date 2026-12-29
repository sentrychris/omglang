# The toolkit's tests

`tests/ui.sh` builds and runs `ui_test.omg`, which tests
[`tools/ui/`](../../tools/ui/README.md) without opening a window: it
gives a `Window` the events that `window_poll()` would return, with a
clock of its own, and looks at what `Window.outline()` says and at the
pixels in `Window.pic`.

- Each kind of widget is used with the mouse and with the keys.
- A random user presses, drags and types in the gallery, 3,000 times.
  Every tenth time or so, what the window drew piece by piece is
  compared with the same window drawn in one go: a widget that forgot
  `damage()` shows there. The seed is fixed. For a longer hunt with
  another one:

  ```sh
  bin/omg --build tests/ui/ui_test.omg ui_test
  OMG_FONTS=tools/draw/fonts ./ui_test FOLDER --random SEED STEPS
  ```

  Where omg builds through C, the suite builds without optimisation and
  passes `--quick`: 400 times instead of 3,000.

  The first fault is printed with its step, and saved in `FOLDER` as
  `monkey-seen.png` and `monkey-right.png`.
- The contrast of every pair of colours that text is drawn in is worked
  out for both themes.
- The programs in the guide are put together and run.
- `std_ui.omg` uses the toolkit under the names of std/ui.
- `windows.omg` opens real windows, three of them, where there is a
  display: on Windows, and on Linux with Xvfb.

## Pictures

`pictures.txt` holds the CRC-32 of the pages of the gallery at a scale
of 1 and 2 in the light theme, and at 1 in the dark one, and of one
small window. They were made by the toolkit itself and looked at. They
are the same as machine code, through C and as JavaScript; the VM draws
only the small one here, because the rest takes it minutes.

When a change is meant to change them, look at the new ones and write
them down:

```sh
OMG_FONTS=tools/draw/fonts ./ui_test FOLDER --pictures     # FOLDER/*.png
OMG_FONTS=tools/draw/fonts ./ui_test FOLDER --pictures | sed 's/^picture //' > tests/ui/pictures.txt
```

A change in `tools/draw` that moves letters changes them too.
