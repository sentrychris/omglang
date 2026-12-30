# 128. Programs with windows, as people know them

2026-12-30. Accepted; built. Sharp windows and `--icon` are tested. An `.app` starts on a Mac, but `codesign --verify` refuses its
signature still ("code has no resources but signature indicates they must be present"). Part of L67, after [ADR 82](0082-the-same-omg-on-every-system.md): where systems differ, the runtime makes up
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

### Sharp windows: `window_scale()` and `sharp`

    window_scale()                              # 1.0, 1.25, 1.5, 2.0 ...
    window_open(title, w, h, {sharp: true})

`window_scale()` says how many pixels of the screen, side by side, make one pixel of ordinary size, as a Float. It only asks.

A window that is opened with `sharp: true` is measured in the pixels of the screen: the size that `window_open` is given, what
`window_draw` shows without making it larger or smaller, and all places and sizes that `window_poll` tells. A window without it is
enlarged by the system, as before, also beside a sharp one.

So a program that wants to be sharp draws that many times larger:

    alloc scale := window_scale()
    alloc win := window_open("Hello", int(400 * scale), int(300 * scale), {sharp: true})

- The number is that of the main screen. When a sharp window comes to a screen with another one, or the person
  chooses another, `window_poll` tells it `["scale", 2.0]`. The window keeps the size that it has for the eye, so
  a `["resize", ...]` follows, unless it fills the screen and so has as many pixels as before.
- Another name than `sharp` in the options is a `ValueError`, as with `process_start`.
- On Linux the number is what the desktop tells programs (`Xft.dpi` of the X server, 96 for 1.0), and 1.0 where it says nothing.
  X11 enlarges no window, so one without `sharp` has the pixels of the screen too, as before. It only hears nothing of the scale.
- Windows can do this window by window from Windows 10 1607 on. Before that the number is 1.0, and every window
  is enlarged by the system.
- Where there is no screen it is the same error as that of `window_open`; through C and in JavaScript, which have
  no windows, `SystemError.Unsupported`.

`std/ui` asks by itself and opens sharp windows: its programs are sharp without a change. `OMG_SCALE` goes before it.

### A picture: `--icon`

    omg --build --window --icon game.png game.omg game.exe

puts a picture into a program for Windows, where Explorer, the taskbar and the window itself show it, and into the
`.app` of one for macOS. It is a square PNG of 256, 512 or 1024 pixels, or a file that has several sizes: `.ico` for Windows, `.icns`
for macOS. macOS makes smaller ones from it. Windows does so badly, from one line in sixteen, so `omg` puts the sizes
that it asks for into the program: 16, 20, 24, 32, 40, 48, 64 and 256. A program for the terminal can have a picture too. On Linux, where a picture belongs to the file that puts
a program into the menu and not to the program, it is an error that says so.

### `.app` for macOS

    omg --build --window game.omg Game.app --target macos-arm64

A name that ends in `.app` makes the folder: `Contents/MacOS/Game` is the program, `Contents/Info.plist` describes
it, and `Contents/Resources` has the picture. It is signed as a whole, without a name, as `codesign -s -` does, and can be made on every
system. What lies in `Contents/Resources` when it is built belongs to the program and is signed with it, and an `Info.plist` that
somebody has changed (a version, a name that no other program has) stays as it is. The program starts with the folder `/`, as every program that is started from the Finder: it finds what belongs
to it beside `executable_path()`.

## Why not something else

- **Real pixels for every program from now on.** Each one written so far would open a window of half the size on a
  notebook, with letters that nobody can read.
- **`window_draw` with a larger picture than the window**, which it makes smaller today. Then the place of the pointer
  and the size of the picture would be in different units, in some programs and not in others.
- **`window_scale()` that also changes what is opened after it**, which was the first proposal. Then a library that only wants to
  know the number, or a new `std/ui`, makes the windows of the program that uses it half as large
  ([ADR 83](0083-what-stays.md): no other meaning without a word).
- **By `std/ffi`, in `std/ui` alone.** On a Mac the runtime makes the surface that the picture goes to, and games draw without
  `std/ui`.
- **A file with settings for the picture and the name** (`omg.toml` belongs to packages). One word on the line is enough for a
  picture; more can come later without a change to this.

## Consequences

- One more builtin in all runtimes, and an option for another; two of the runtimes have only the error. The new event comes
  only to windows that asked for it, so no program that is written already can meet it.
- Who draws sharp draws more: at 200 % a picture has four times as many pixels.
- `omg` writes a section with resources into programs for Windows, only for those with a picture. The others stay as they are, byte for byte.
- `omg` can read PNGs now, for this alone (`src/backends/icons.omg`): 0.03 s for one of 256 x 256.
- The signature of an `.app` covers its files. Who changes one has to build it again. A person who gets one from the internet is
  warned by macOS, as with every program whose maker has not paid Apple; the manual says what to do.
