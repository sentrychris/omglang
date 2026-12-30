# 128. Programs with windows, as people know them

2026-12-30. Proposed. Part of L67, after [ADR 82](0082-the-same-omg-on-every-system.md): where systems differ, the runtime makes up
for it.

## Context

`omg --build --window` makes a program that lives in its window. Whoever starts one on Windows or macOS sees
at once that it is not like the others:

- **It is blurred.** Most notebooks have more pixels than fit the size of a letter, and the system is
  set to 125, 150 or 200 %. A program that says nothing about it is drawn as if the screen had fewer pixels,
  and enlarged: Windows does that to every OMG program, and on a Mac one pixel of the program is a square of four.
  A program cannot ask, so `std/ui` cannot do better either, although it can draw at any scale.
- **It has no picture of its own.** Explorer, the taskbar and the Dock show the one for "some program".
- **On a Mac it is a file for the terminal.** A double click opens Terminal beside it. What macOS takes for a
  program with windows is a folder, `NAME.app`, with a description of it in a file.

## Decision

### Sharp windows: `window_scale()`

    window_scale()          # 1.0, 1.25, 1.5, 2.0 ...

says how many pixels of the screen, side by side, make one pixel of ordinary size, as a Float, and
**from the first call on, the windows that this program opens are measured in the pixels of the screen**: what
`window_open` is given, what `window_draw` shows without making it larger or smaller, and all places and sizes that `window_poll` tells. A program
that never asks is enlarged by the system, as before, and need not know that there is such a thing.

So a program that wants to be sharp asks once, before it opens a window, and draws that many times larger:

    alloc scale := window_scale()
    alloc win := window_open("Hello", int(400 * scale), int(300 * scale))

- The number is that of the main screen. When a window comes to a screen with another one, or the person
  chooses another, `window_poll` tells it `["scale", 2.0]`, and the window keeps the size that it has for the eye:
  a `["resize", ...]` follows. Only windows opened after the first call hear of it.
- Windows opened before the first call stay as they were.
- On Linux it is what the desktop tells programs (`Xft.dpi` of the X server, 96 for 1.0), and 1.0 where it says nothing.
- Where there is no screen it is the same error as that of `window_open`; through C and in JavaScript, which have
  no windows, `SystemError.Unsupported`.

`std/ui` asks by itself: its programs are sharp without a change. `OMG_SCALE` goes before it.

### A picture: `--icon`

    omg --build --window --icon game.png game.omg game.exe

puts a picture into a program for Windows, where Explorer, the taskbar and the window itself show it, and into the
`.app` of one for macOS. It is a square PNG of 256 x 256, or a file that has several sizes: `.ico` for Windows, `.icns`
for macOS. The system makes smaller ones from it. On Linux, where a picture belongs to the file that puts
a program into the menu and not to the program, it is an error that says so.

### `.app` for macOS

    omg --build --window game.omg Game.app --target macos-arm64

A name that ends in `.app` makes the folder: `Contents/MacOS/Game` is the program, `Contents/Info.plist` describes
it, and `Contents/Resources` has the picture. It is signed as a whole, without a name, as `codesign -s -` does, and can be made on every
system. The program starts with the folder `/`, as every program that is started from the Finder: it finds what belongs
to it beside `executable_path()`.

## Why not something else

- **Real pixels for every program from now on.** Each one written so far would open a window of half the size on a
  notebook, with letters that nobody can read.
- **`window_draw` with a larger picture than the window**, which it makes smaller today. Then the place of the pointer
  and the size of the picture would be in different units, in some programs and not in others.
- **A setting of `window_open`.** The scale has to be known before the window is opened, to say how large it is to be, so the
  question comes first anyway.
- **By `std/ffi`, in `std/ui` alone.** On a Mac the runtime makes the surface that the picture goes to, and games draw without
  `std/ui`.
- **A file with settings for the picture and the name** (`omg.toml` belongs to packages). One word on the line is enough for a
  picture; more can come later without a change to this.

## Consequences

- One more builtin in all runtimes; two of them have only the error. The new event comes only to programs that have asked for
  the scale, so none that is written already can meet it.
- A program that asks has to draw larger, and it draws more: at 200 % a picture has four times as many pixels.
- Windows asks for the scale by functions that came with Windows 10 1607. Before that the number is right for the
  whole time of the program, and a window on another screen is enlarged by the system.
- `omg` writes a section with resources into programs for Windows, only for those with a picture. The others stay as they are, byte for byte.
- The signature of an `.app` covers its files. Who changes one has to build it again. A person who gets one from the internet is
  warned by macOS, as with every program whose maker has not paid Apple; the manual says what to do.
