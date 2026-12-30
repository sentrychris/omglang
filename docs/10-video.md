# 10. A window, sound, and a video player

`tools/video/play.omg` plays an MP4 file, pictures and sound:

```sh
omg --build tools/video/play.omg play
./play clip.mp4
```

Everything between the file and the screen and loudspeakers is OMG.
The MP4 reader, the H.264 decoder and the AAC decoder are OMG programs,
and the window and the sound are opened by the runtime, itself OMG,
speaking to the system directly. No library is linked in and no other
program is started: `play` is one executable of about 1.3 MB, and
`--target windows-x64` gives the same thing for Windows from Linux.

It is an example, and small on purpose. To watch films there is
[OMG Films](../tools/apps/films/README.md), with buttons, a time line,
subtitles, Matroska files and more kinds of sound, which is built on the
same readers and decoders.

This page covers the builtins that give a program a window and the
five that give it sound, then the video tools built on them.

- [A window](#a-window)
- [How the window gets on the screen](#how-the-window-gets-on-the-screen)
- [Sound](#sound)
- [How the sound gets to the loudspeakers](#how-the-sound-gets-to-the-loudspeakers)
- [The player](#the-player)
- [Reading an MP4 file](#reading-an-mp4-file)
- [Films of any kind](#films-of-any-kind)
- [Decoding H.264](#decoding-h264)
- [Decoding VP8](#decoding-vp8)
- [Decoding VP9](#decoding-vp9)
- [Decoding AV1](#decoding-av1)
- [Decoding H.265](#decoding-h265)
- [Colours](#colours)
- [Decoding AAC](#decoding-aac)
- [Decoding HE-AAC](#decoding-he-aac)
- [How fast it is](#how-fast-it-is)
- [How it is tested](#how-it-is-tested)
- [Patents](#patents)
- [What is not there](#what-is-not-there)

## A window

| Builtin | What it does |
| ------- | ------------ |
| `window_open(title, width, height)` | Open a window whose inside is `width` x `height` pixels. Returns a handle. |
| `window_open(title, width, height, {sharp: true})` | The same in the pixels of the screen: see [below](#sharp-on-every-screen). |
| `window_scale()` | How many of those make one pixel of ordinary size, side by side: `1.0`, `1.25`, `1.5`, `2.0`. |
| `window_draw(win, pixels, width)` | Show a picture: a list with one int per pixel, or a byte list with four bytes for each: blue, green, red and one that means nothing. |
| `window_poll(win)` | The next thing that happened to the window, or `false`. Never waits. |
| `window_title(win, title)` | Give the window a new title. |
| `window_cursor(win, shape)` | The shape of the pointer over the window: `"arrow"`, `"hand"` or `"text"`, `"wait"` while the program is busy, `"move"`, and for an edge that can be dragged `"size-h"` (left and right), `"size-v"` (up and down), `"size-down"` (along `\`) and `"size-up"` (along `/`). |
| `clipboard_get(win)` | The text on the system's clipboard; `""` when it holds none. |
| `clipboard_set(win, text)` | Put a text on the system's clipboard. |
| `window_close(win)` | Close it. |

A complete program:

```omg
alloc w := 320
alloc h := 240
alloc win := window_open("hello", w, h)
alloc pixels := list_repeat(0, w * h)

alloc t := 0
alloc open := true
loop open {
    # a picture: one number per pixel, red * 65536 + green * 256 + blue
    alloc y := 0
    loop y < h {
        alloc x := 0
        loop x < w {
            pixels[y * w + x] := (((x + t) & 0xff) << 16) | ((y & 0xff) << 8) | 0x80
            x += 1
        }
        y += 1
    }
    window_draw(win, pixels, w)

    # what the user did since last time
    alloc ev := window_poll(win)
    loop ev != false {
        if ev[0] == "close" or (ev[0] == "key" and ev[1] == "q") {
            open := false
        }
        ev := window_poll(win)
    }
    sleep_ms(20)
    t += 4
}
window_close(win)
```

**The picture.** `pixels` holds the rows from the top, one after
another, and `width` says how long a row is; the height follows from
the length of the list. A pixel is `red * 65536 + green * 256 + blue`,
each from 0 to 255. The picture does not have to be the size of the
window. It is scaled to fit, keeping its shape, with black bars where
the shapes differ, so a program draws at the size it likes and the
user resizes the window as they like. The window keeps the last
picture and repaints it by itself when it has been covered.

**What happened.** `window_poll` returns `false` when there is nothing,
and otherwise one of:

| Value | Meaning |
| ----- | ------- |
| `["key", name, held]` | A key went down. |
| `["keyup", name, held]` | A key came up again. |
| `["move", x, y, held]` | The pointer moved over the window. |
| `["down", x, y, button, held]` | A mouse button went down: 1 the left one, 2 the middle, 3 the right. |
| `["up", x, y, button, held]` | It came up again. |
| `["wheel", x, y, turn, held]` | The wheel turned: 1 for a notch away from the user, -1 for one towards. |
| `["resize", width, height]` | The window has a new size. The picture has already been fitted to it. |
| `["scale", s]` | Only for a sharp window: what `window_scale` says is `s` where the window is now. |
| `["close"]` | The user closed the window. It is gone: stop drawing. |

Keys that print are named by their character: `"a"`, `"A"` with Shift,
`"7"`, `"."`, `"é"`. The others are `"space"`, `"enter"`, `"escape"`,
`"tab"`, `"backspace"`, `"insert"`, `"delete"`, `"left"`, `"right"`, `"up"`,
`"down"`, `"home"`, `"end"`, `"pageup"`, `"pagedown"` and `"f1"` to
`"f12"`. `held` says what was held down with the key or the mouse: 1
for Shift, 2 for Ctrl, 4 for Alt, added up, so Ctrl and `l` together is
`["key", "l", 2]`, and a click with Shift `["down", x, y, 1, 1]`.

On keyboards with dead keys `´` and then `e` come as one key, `"é"`. When the
two do not go together they come one after the other, `"´"` and `"q"`; `´` and
space are `"´"`, and Backspace takes the `´` back.

Every `"key"` is followed by a `"keyup"` with the same name, also when Shift
has changed meanwhile, so a game can keep a list of what is down. While a
key is held `"key"` comes again and again. When the window loses the
keyboard, its keys come up at once.

`x` and `y` count pixels of the window from its top left corner. They
are places in the picture too when the picture is the size of the
window, which a program that wants a mouse sees to: it draws a new
picture of the new size whenever a `"resize"` comes. While a button is
held, the pointer is followed outside the window as well, so a drag
that leaves the window still ends with its `"up"`.

**The clipboard.** `clipboard_set` puts a text where the system's
paste finds it, and `clipboard_get` returns what another program (or
this one) copied. On Linux the text stays with the program that copied
it and is handed over when someone pastes, as X11 has it, so it is
gone once the program's last window closes unless a clipboard manager
kept a copy. All windows of a program share the one clipboard; which of
them is named makes no difference.

**Several windows.** `window_open` can be called again while a window is
open, up to 64 of them. Each has a handle, a picture, a title and a
pointer shape of its own, and `window_poll(win)` tells what happened to
that one: what the user did elsewhere waits until the program asks about
that window. So the loop above becomes a loop over the windows:

```omg
for win in windows {
    alloc ev := window_poll(win)
    loop ev != false {
        handle(win, ev)
        ev := window_poll(win)
    }
}
```

A window that has been covered is painted again whichever window the
program asks about. A window it does not ask about at all, because a
question has to be answered in another one first, keeps up to 1024
events on Linux, and of the places the pointer went to only the last.

Call `window_poll` often, in a loop until it returns `false`. It is
also what keeps the window alive: a program that stops calling it has
a window the system reports as not responding.

**Limits.** There is no text drawing: it is a surface for pictures, and a program that wants letters draws them
itself. A program that has a window is still a console
program: `emit` goes to the terminal it was started from. When Windows starts one with a double
click it opens a terminal beside it, unless the program was
[built with `--window`](08-windows.md#using-it). There is `--icon` too, for its picture, and
[`.app`](01-quickstart.md#macos) for the Dock of a Mac.

**Where it works.** In a program run by `omg` or built with
`omg --build` for Linux, Windows or macOS. Built through C
(`--target c`) or as JavaScript, the window builtins are there and raise
`SystemError.Unsupported`, which a program can catch. `window_open`
raises a `SystemError` too when there is nowhere to show a window (on
Linux: `DISPLAY` is not set, or no X server answers there; on macOS: the program
was started by a service or over ssh, and nobody is at the screen).

On a Mac the Command key counts as Ctrl, and Ctrl with a click is the right button, as
people expect of it there. On a Retina screen each pixel of a picture is four small ones, unless the window is
[sharp](#sharp-on-every-screen).

### Sharp on every screen

The screens of many notebooks have more pixels than are
needed to read, and the system is set to 125, 150 or 200 %. There Windows and macOS enlarge the windows of a program
that says nothing about it: they have the right size, but one pixel of the picture is several of the screen, and letters
look blurred or coarse. A program that wants all the pixels says so, and draws that many times larger:

```omg
alloc scale := window_scale()
alloc win := window_open("Sharp", int(400 * scale), int(300 * scale), {sharp: true})
```

Everything about such a window is in the pixels of the screen: its size, the places of the pointer, and the picture, which
is not enlarged when it is as large as the window. When the user moves it to another screen or changes the setting,
`window_poll` tells `["scale", s]`. The window keeps the size that it has for the eye, so
mostly a `["resize", width, height]` comes right after it, and that is when to draw the picture again. `std/ui` does all of this by itself.

On Linux `window_scale` is what the desktop tells its programs (`Xft.dpi`, a setting that all desktops write), and nothing
is enlarged there, also not a window without `sharp`. Windows before Windows 10 1607 cannot do it for one window
alone: `window_scale` is 1.0 there and all windows are enlarged.

## How the window gets on the screen

No system's window code is linked into an OMG program; there is
no linker. The runtime does what a C program's libraries would do.

**Linux** (`src/runtime/x64/linux.omg`). An X server is a program that
listens on a socket; drawing is a conversation with it. The runtime
connects to the socket `DISPLAY` names (`/tmp/.X11-unix/X0` for `:0`,
TCP for `host:0`), introduces itself, with the cookie from
`~/.Xauthority` if there is one, and then sends the requests of the
X11 core protocol as bytes it lays out itself: create a window, name
it, map it, and for every picture `PutImage` with the pixels. Events
(key presses, exposures, a new size, the close button) arrive on the
same socket and `window_poll` reads them. Wayland desktops run an X
server for programs like this one (XWayland), so it works there too,
as long as `DISPLAY` is set.

**Windows** (`src/runtime/x64/windows.omg`). The executable imports
what it needs from `user32.dll` and `gdi32.dll` the same way it
imports file and console functions from `kernel32.dll`: the names go in
the import table that OMG's PE writer builds, and Windows fills in the
addresses when the program starts. A window class, `CreateWindowExW`,
a message loop run from `window_poll`, and `SetDIBitsToDevice` to put
the pixels up. Only a program that uses a window imports these two
libraries.

**macOS** (`src/runtime/x64/macos.omg`). Windows belong to AppKit there, a library
for Objective-C. What a program in that language does is a call of `objc_msgSend` with
an object, the name of a message and what goes with it, and the runtime does the same: it
makes an `NSWindow`, takes the events from `NSApplication` in `window_poll`, and says itself
what the close button does. A picture goes into an `IOSurface`, memory that the window server
sees as well, and there are three of them, so that the one on the screen is never drawn
into. The libraries are opened when the first window is, so other programs start
without them.

The part that is the same on all three, scaling the picture into a block of
pixels in the form that they take, is in
`src/runtime/x64/builtins.omg`. It runs as machine code whether the
program is built or interpreted, so `window_draw` costs the same either
way.

That form is four bytes a pixel. A byte list that has them like this already
is only copied, and takes a quarter of the memory of a list of numbers. For
large pictures it is the better one: `bytes_copy` fills and moves whole
rows of it.

## Sound

| Builtin | What it does |
| ------- | ------------ |
| `audio_open(rate, channels)` | Open the loudspeakers for sound at `rate` moments a second, with 1 or 2 channels. Returns a handle. |
| `audio_write(audio, samples, from)` | Hand over samples from position `from` of a list, as many as there is room for. Returns how many it took. Never waits. |
| `audio_played(audio)` | How many moments have been heard so far. |
| `audio_pause(audio, on)` | Hold the sound where it is (`true`), or let it go on (`false`). |
| `audio_close(audio)` | Stop at once and let go of the device. |

A complete program, which plays a note that dies away:

```omg
alloc rate := 44100
alloc out := audio_open(rate, 1)

# one second: a 441 Hz saw wave, getting quieter
alloc samples := list_repeat(0, rate)
alloc i := 0
loop i < rate {
    samples[i] := ((i % 100) * 200 - 10000) * (rate - i) // rate
    i += 1
}

# hand it over a piece at a time, until all of it has been heard
alloc at := 0
loop audio_played(out) < rate {
    at += audio_write(out, samples, at)
    sleep_ms(10)
}
audio_close(out)
```

**The samples.** Sound is a list of ints from -32768 to 32767 (what is
beyond is clipped), `rate` of them for every second. With two channels
they alternate, left then right, and a "moment" is one of each: a
second of stereo at 48000 is a list of 96000.

**Writing never waits.** About half a second of sound can be waiting
to be played. `audio_write` takes what fits of the list from `from`
on, and returns how many samples that was; when nothing fits it
returns 0. So a program keeps its place in its samples, adds what each
call returned, does something else (draws a picture, sleeps a few
milliseconds) and calls again. Whatever was written is played, even if
no more follows.

**The count is a clock.** `audio_played` says how many moments have
come out of the loudspeakers since `audio_open`: divide by the rate for
seconds. It never goes back and never passes what was written. A
program that shows pictures to sound should go by this count and not
by `time_ms()`: a sound device runs at its own speed, a little off the
computer's clock, and over a film the two drift apart by more than a
picture. While paused the count stands still.

**Stopping.** `audio_close` throws away what has not been heard yet.
To let a sound finish, wait until `audio_played` has reached what was
written, as the program above does. To jump to another place in a
piece, close and open again.

**Limits.** One stream at a time, 16 bits, one or two channels, to the
device the system has chosen. There is no recording and no volume
control (scale the samples).

**Where it works.** As the window: in a program run by `omg` or built
with `omg --build` for Linux, Windows or macOS, and as `SystemError.Unsupported`
when built through C or as JavaScript. `audio_open` raises a
`SystemError` too when there is nothing to play on: on Linux when no
sound server answers, on Windows and macOS when there is no sound device.

## How the sound gets to the loudspeakers

**Linux** (`src/runtime/x64/linux.omg`). Programs on a Linux desktop do
not open the sound card; they talk to a sound server that mixes
everybody's sound. For years that was PulseAudio, and its successor
PipeWire still answers PulseAudio's protocol on PulseAudio's socket,
so one protocol covers the desktops there are (and WSL, which runs a
PulseAudio server for Windows to listen to). The runtime connects to
the socket (`$XDG_RUNTIME_DIR/pulse/native`, or what `PULSE_SERVER`
names), shows the cookie from `~/.config/pulse/cookie`, and creates a
playback stream, each a command it lays out itself: a 20-byte header,
then values each with a one-letter tag in front. The server then says
how many bytes it wants (that is the "room" `audio_write` goes by),
sound goes over as the same header with the samples behind it, and for
`audio_played` the server is asked how far it has read and how long
its own pipe to the loudspeaker is. A machine with bare ALSA and no
sound server is not covered.

There is also a sound server written in OMG, made for OMG OS and usable
on Linux: [`tools/desktop/sound`](../tools/desktop/sound/README.md). It
answers the same commands, so programs need no change to play through
it.

**Windows** (`src/runtime/x64/windows.omg`). Nine functions of
`winmm.dll`, imported like the window's: `waveOutOpen`, then blocks of
samples handed over with `waveOutWrite`, 32 of them of a thirty-second
of a second each, used in a ring. Windows marks each block when it has
played it, and looking at those marks tells how much room there is, so
nothing waits and Windows never has to call back into the program.
`waveOutGetPosition` is the count. Only a program that uses sound
imports this library.

**macOS** (`src/runtime/x64/macos.omg`). An audio queue of the AudioToolbox library, with
buffers that go round in the same way. Such a queue says that it has played a buffer
by calling the program from a thread of its own, which the runtime has no use for; it looks at the
time of the queue instead, which is also the count.

Clipping the samples to 16 bits and packing them is in
`src/runtime/x64/builtins.omg`, the same for all.

## The player

```sh
omg --build tools/video/play.omg play        # or: play.exe --target windows-x64
./play clip.mp4 [--loop] [--scale N] [--fast] [--mute]
```

| Key | Does |
| --- | ---- |
| space | pause, and go on |
| `.` | while paused: show the next picture |
| left, right | jump five seconds back or forward |
| down, up | jump a minute back or forward |
| `1` to `9` | jump to a tenth, two tenths, ... of the way through |
| home, `0` | back to the start |
| `q`, escape | quit (so does closing the window) |

`--loop` starts again at the end. `--scale N` opens the window N times
the size of the video (small videos get 2 or 3 by default). `--fast`
does not wait for each picture's time, which measures how fast the
machine can go; it plays no sound, and neither does `--mute`.

**Sound keeps the time.** The player decodes the sound a little ahead
and keeps half a second of it waiting in the device. A picture is
shown when `audio_played` says the sound has reached its moment, so
the two cannot drift apart however long the film. Pausing holds the
sound; a jump closes the stream and opens it again at the new place.
A file without sound, or with sound that cannot be played (another
codec, no sound server), is shown by the computer's clock, and the
player says why there is no sound. A file with sound and no video is
played without a window, until its end or Ctrl+C.

A jump lands on the last picture before the place asked for that is
complete in itself, since decoding can only start at one of those;
files have one every second or every few seconds.

Pictures are shown at the times the file gives them. A file stores
them in the order they are needed for decoding, which is not always the
order they are shown in, so the player decodes a few ahead of the one
on show, in the time it would otherwise spend waiting.

When the machine cannot decode as fast as the file asks, the player
leaves out what it can. Most pictures are needed to build later ones
and must be decoded, but many files also hold pictures that nothing is
built from (`h264.droppable(sample)` tells): those are not decoded at
all. Where drawing takes long next to decoding, some pictures are
decoded but not drawn. If all that is not enough, the video runs slow
rather than freezes. Sound cannot run slow. When the pictures fall
half a second behind it, the sound is started again from where the
pictures are, and the third time that happens the player gives the
sound up and goes on without. At the end the player prints what
happened:

```
flower.mp4: 960x540, 150 pictures, 29.9 a second
sound: AAC, 48000 Hz, two channels
138 pictures shown in 4.9 s: 27.6 a second
decoding took 23.4 ms a picture, drawing 7.3 ms
10 pictures were left out, to keep up
2 pictures were decoded but not drawn, to keep up
```

`omg tools/video/play.omg clip.mp4` plays it without a build. On the
interpreter (`--vm`) it works, but far too slowly for anything larger
than a postage stamp.

The player is 840 lines. Without the timing it is a few modules put
together:

```omg
import "mp4.omg" as mp4
import "h264.omg" as h264
import "colour.omg" as colour

alloc m := mp4.open("clip.mp4")
h264.set_config(m.config)
alloc info := h264.info()
colour.choose_for(info)
alloc win := window_open("clip", info.width, info.height)
alloc rgb := list_repeat(0, info.width * info.height)
alloc i := 0
loop i < m.count {
    alloc pic := h264.decode(mp4.read_sample(m, i))
    if pic != false {
        colour.numbers(pic.y, pic.u, pic.v, info.coded_width, info.crop_left, info.crop_top, info.width, info.height, rgb)
        window_draw(win, rgb, info.width)
        h264.release(pic)
    }
    i += 1
}
```

(which shows the pictures as fast as they come, in the order they are
stored; `play.omg` adds the timing, the order of showing, the sound
and the keys.)

## Reading an MP4 file

`tools/video/mp4.omg`. An MP4 file is a tree of boxes: four bytes of
length, four of name, then the contents, which may be more boxes. The
pictures are all in one box, `mdat`, as a run of bytes with nothing to
say where one ends. The index is in another, `moov`: for each track a
handful of tables that give every sample's size, where it starts, when
it is decoded and shown, and whether decoding can start there.

`mp4.open(path)` reads only the index and returns a dict:

| Key | What it holds |
| --- | ------------- |
| `codec` | `"avc1"` for H.264; whatever the file says otherwise |
| `config` | the decoder's configuration (for H.264 the `avcC` box), a byte list |
| `width`, `height` | of the video |
| `timescale`, `duration` | ticks in a second; length of the track in ticks |
| `count` | number of samples (pictures) |
| `sizes`, `offsets` | per sample: its length, and where it starts in the file |
| `dts`, `pts` | per sample: when to decode it, when to show it, in ticks |
| `sync` | per sample: 1 when decoding can start there |
| `order` | sample numbers in the order they are shown |
| `start` | the tick at which the film begins, when the file says its first pictures are not shown |
| `audio` | codec of the sound track, `""` when there is none |
| `sound` | the sound track, or `false`: a dict with `codec` (`"mp4a"` for AAC), `config` (the `esds` box), `rate`, `channels`, and `timescale`, `duration`, `count`, `sizes`, `offsets`, `dts` and `start` as above |

`mp4.read_sample(m, i)` seeks and reads one sample of the video as a
byte list, `mp4.read_sound(m, i)` one of the sound track;
`mp4.close(m)` closes the file. The file is never read whole, so its
size does not matter. A file with sound and no video opens too, with
`codec` `""` and `count` 0.

That is the simple way. `mp4.look(path)` tells of all the tracks of a file,
several with sound and those with subtitles too, how a phone was held, and what
shape a pixel has; `mp4.index(m, track)` then reads the tables of one. Both read
files in pieces, as web sites send them (moof boxes).

`tools/video/mp4info.omg` prints what a file holds, and with `--frames`
decodes it and prints a checksum for every picture:

```
$ omg tools/video/mp4info.omg tests/video/sound.mp4
# video: avc1 82x66, 12 frames, 0.800 s, 15.0 frames a second
# audio: mp4a 48000 Hz, 2 channels, 39 blocks, 0.821 s
```

`tools/video/aacinfo.omg` does the same for the sound track: a
checksum for every block, or with `--pcm out.raw` the samples
themselves, to listen to or to compare with another decoder's.

## Films of any kind

`tools/video/film.omg` opens MP4, MOV, Matroska and WebM files and recordings of
television and camcorders (`.ts`, `.mts`, `.m2ts`) in one way, and hands out what is
in them as packets: a time, how long it is shown, the bytes.

```omg
import "film.omg" as film

alloc f := film.open("holiday.mkv")
for t in f.tracks { emit f"{t.id}: {t.kind} {t.format} {t.language}" }
f.want([1, 2])                      # packets of these tracks
f.seek(60000)                       # from about a minute on
loop true {
    alloc p := f.next()
    if p == false { break }
    emit f"{p.track} at {p.at} us, {length(p.data)} bytes"
}
f.close()
```

`decoder.omg` has the decoders for the pictures, all used in the same way:

```omg
import "decoder.omg" as decoder

alloc track := film.choose(f, "video", decoder.can)
alloc d := decoder.of(track)
f.want([track.id])
alloc pic := d.give(f.next().data)  # {y, u, v}, or false: there is none to show
emit d.info()                       # its size, and what its numbers mean
d.release(pic)
d.close()
```

| File | What it does |
| ---- | ------------ |
| `film.omg` | the first of the two. Its first lines list what a track and a packet hold |
| `mkv.omg` | Matroska and WebM: a tree of elements, in which the packets of all tracks lie one after the other. It is read from front to back, and a jump uses the list of places that most files have |
| `ts.omg`, `streams.omg` | [recordings of television and camcorders](#recordings-of-television-and-camcorders) |
| `words.omg` | subtitles: SubRip, WebVTT, SubStation, and those of MP4 files; from a file or a track |
| `drawn.omg` | [subtitles that are pictures](#subtitles-that-are-pictures): those of Blu-ray and DVD, from a file or a track, and those of television |
| [`tools/audio/packets.omg`](../tools/audio/README.md) | the sound of a track: AAC, MP3, MP2, Opus, Vorbis, FLAC, Apple Lossless, AC-3 and E-AC-3, and samples that are not packed |

`f.chapters` lists where the chapters begin, `{at, names}` with a name for each language,
and `f.called(chapter, "de", "DE")` gives the one to show. Matroska has them in an element
of its own, in several ways to divide a film if it wants to; MP4 in a track of texts that
another one names, in the list that Nero invented, or both, and then the longer one counts.

Times are in microseconds and begin where the film does, whatever the file counts
from. What lies before 0 is only needed by what comes after it. No reader believes
a file: sizes are held against what is there, and a broken file is read as far as
it makes sense or refused with an error.

### Recordings of television and camcorders

What an antenna receives, and what many camcorders and Blu-ray discs hold, is not a file with a
list of what is in it but a stream that anybody can begin to read anywhere: pieces of 188 bytes
(in `.m2ts` and `.mts` with four more in front), each with the number of the row it belongs to,
and every now and then a table that says what the rows are. `ts.omg` puts the pieces of each row
together, `streams.omg` finds in it where a picture or a block of sound begins.

- **There is no list of places.** How long the film is comes from the first and the last time in
  it. A jump halves the file until it is near, and looks back for a picture that needs no other.
- **The clock jumps**: it starts anew after 26 hours, and wherever two recordings were put one
  behind the other or a piece was cut out. When the file is opened the times are looked at in 16
  places, in 64 if it has more than 256 MB. Where more time went by between two of them than 10
  seconds and one and a half times what is usual in this file, or less than none, the place is
  searched, and what follows gets times that go on.
  - A piece that was cut out and is shorter than that is only noticed when the film gets there: until
    then its length is too long by as much. In a film of two hours that can be a minute or two.
  - Where less than 10 seconds are missing, the film stands still for as long, as after bad reception.
- **A time can be wrong**, where bits were lost. So one that does not fit is only believed when the
  next one fits to it.
- **Pieces are missing**, in the best of recordings. They are numbered from 0 to 15, so that
  shows. With H.264 the film goes on at the next picture that needs none of what is lost; with
  MPEG-2 the pictures are shown with what is there, and the holes are closed within half a second.
- Of several programs in one stream the first with something to play is taken. What is encrypted
  is refused with an error that says so.
- **For a long time nothing may come** in the rows that are wanted, and a file may be as large as a
  disc. With `f.patience` more than 0, `next()` returns `none` after so many bytes without a
  packet, and `f.reached` says up to which moment (in microseconds) there was nothing.

It reads H.264, MPEG-2 and MPEG-1, AAC, MP2, MP3, AC-3 and E-AC-3, and the subtitles of
television (DVB).

### Subtitles that are pictures

```omg
import "drawn.omg" as drawn

alloc r := drawn.Reader(track)      # track.format is "pgs" or "vobsub"
r.take(p)                           # its packets, one after the other
for cue in r.cues.at(60000000) {    # after a minute
    for piece in cue.drawn.pieces { emit f"{piece.w} x {piece.h} at {piece.x}, {piece.y}" }
}
alloc cues := drawn.read("holiday.idx", 0)      # or of a file: .sup, .idx with .sub
```

- **Blu-ray** (PGS) sends colours, up to 256 with how much each covers, pictures, and what of
  them is where on the screen. What is not said again stays as it was, so a jump goes
  to a place where all is said again.
- **DVD** (VobSub) has four colours of the sixteen in the head of the file, rows of runs, first
  the even rows and then the odd ones, and a list of orders with the times at which it comes
  and goes. The size of the screen and the sixteen colours are lines of text, as in an
  `.idx` file.
- **Television** (DVB) divides the screen into regions, each with colours of its own (4, 16 or
  256), and puts objects into them, which can come again later. Rows are packed in three ways,
  first those of the upper field and then those of the lower one. A page is shown until the next
  one comes or its time is over. They are only read from a film (`track.format` is `"dvbsub"`).
  A few bytes can ask for very much, the same large object thousands of times. There are limits
  far above what anybody sends (512 objects in a region, a screen no more than 16 times as wide as
  high); what is beyond them is not shown.

A picture stays packed until it is shown: `drawn.pixels(piece)` unpacks it into one Int for
each pixel, with 16 bits each for blue, green, red and how much it covers, the colours
already multiplied by that. So `drawn.resized` can add up all four at once, and nothing of
the colour below a transparent pixel gets into its neighbours.

How it was compared is in the [guide to its tests](../tests/video/README.md#subtitles-that-are-pictures).

## Decoding H.264

`tools/video/h264.omg`, 7,700 lines, decodes the three profiles of
H.264 that video is usually made in: Baseline, Main and High. That
covers what cameras, phones, screen recorders and `ffmpeg` write by
default, and [interlaced films](#pictures-made-of-two-fields) as television
and camcorders have them, as long as it is 8 bits a sample in 4:2:0, which
is nearly always.

| Proc | Does |
| ---- | ---- |
| `reset()` | Forget everything, to start on another stream. |
| `set_config(bytes)` | Take the `avcC` configuration of an MP4 file. |
| `decode(sample)` | Decode one sample of an MP4 file. Returns a picture, or `false`. |
| `decode_stream(bytes)` | Decode a raw `.h264` stream. Returns a list of pictures, in the order they are shown. |
| `droppable(sample)` | `true` when no other picture is built from this one, so a player in a hurry may skip it. |
| `info()` | `{width, height, coded_width, coded_height, crop_left, crop_top, profile, level, pixel, colours, full}`; the last three are the shape of a pixel and what [colours](#colours) the numbers mean |
| `checksum(pic)` | The number `ffmpeg -f framecrc` prints for the same picture. |
| `release(pic)` | Hand a picture back, so its memory is used again. |

What happens to a picture on its way through, in the order of the file's
sections:

1. **Bits.** The stream is cut into units, the escape bytes are taken
   out, and values are read a bit at a time. There are two ways the
   values are written. In the simpler one (CAVLC) each has a
   variable-length code where small numbers are short. In the other
   (CABAC, an arithmetic coder) every yes-or-no decision is coded in a
   fraction of a bit, according to how likely it is; the likelihoods
   are kept per kind of decision, 460 of them, and adjusted after every
   one. Both sides must adjust them identically, to the bit.
2. **Parameters.** Two kinds of unit describe the stream (its size, how
   pictures are numbered) and are remembered. Every picture then starts
   with a header that refers to them.
3. **Macroblocks.** A picture is a grid of 16x16 blocks. Each is
   *predicted*, either from its neighbours above and to the left in the
   same picture (26 ways of continuing edges into blocks of 4x4, 8x8 or
   16x16), or from another picture, displaced by a motion vector with
   quarter-pixel precision (the in-between positions come from a
   six-tap filter). Blocks can be split down to 4x4, each part with its
   own vector.
4. **Two pictures at once.** In a B picture a block may be predicted
   from two pictures, usually one shown before it and one shown after,
   as their mean. The mean can be weighted, by weights the stream gives
   (which is how a fade is coded cheaply) or by how far away in time
   the two pictures are. A B picture may also send no motion at all for
   a block and have the decoder derive it, from the blocks around or
   from what the same block did in the later picture.
5. **What prediction got wrong.** The difference between the prediction
   and the real picture is stored as the coefficients of a 4x4 or 8x8
   transform, scaled down so that most are zero. The decoder reads
   them, scales them back up, runs the inverse transform and adds the
   result to the prediction.
6. **Deblocking.** Working in blocks leaves visible edges. A filter runs
   over every block edge of the finished picture and smooths it by an
   amount that depends on how the two sides were coded.
7. **Remembering.** Finished pictures are kept for later ones to predict
   from; the stream says how many, and can order them about. Since a B
   picture needs a picture that is shown after it, pictures arrive out
   of order: `decode` returns them as they come and leaves the order to
   the caller (an MP4 file says when each is shown), `decode_stream`
   sorts them.

All of it is integer arithmetic, and the standard pins down every
step, so there is one right answer for every pixel.

Where a loop goes over the samples of a picture, it takes eight at a time: eight
bytes are read into one Int, and one addition or shift works on all of them, with
the bits in between masked out. The six-tap filter, the means of two predictions,
the smoothing of edges and the prediction from neighbours are written like that. The
compiler makes one load out of `b[i] | b[i + 1] << 8 | ... | b[i + 7] << 56`, and
one store out of eight, so this is still ordinary OMG.

### Pictures made of two fields

Television used to send 50 or 60 half pictures a second, each with every other row: a field.
Camcorders and many stations still do. H.264 can code them in three ways, and mix these from one
picture to the next: each field as a picture of its own, where the second may be built from the
first; both together; or both together with a choice for every two macroblocks, one above the
other, whether they hold the rows as they lie or one of them the upper and the other the lower
field. The last one (MBAFF) is what most stations use, and changes nearly everything that looks
at a neighbour: prediction, the likelihoods of the arithmetic coder, motion, and the smoothing
of edges.

`decode` returns a picture when both of its fields are there. Both are shown at once, though
they are from different moments, so an edge that moves quickly looks like a comb. Guessing the
rows between those of one field, as television sets do, is not here yet.

### On several processors

`tools/video/team.omg` decodes one film with several copies of the program (`fork`):

```omg
import "team.omg" as team

alloc t := team.Team(config, 4)             # if team.can()
alloc pic := t.give(packet)                 # as h264.decode, but the picture is still to come
alloc wrong := t.finish(pic)                # wait for it: "", or what is wrong with it
t.release(pic)
t.close()
```

Copy number `n` of `k` decodes every `k`-th picture. Nearly every picture is built from
others, which are being decoded at the same time, so the copies work like people who
paint one long wall: each keeps far enough behind the one before.

- **All of them read everything**, but of the pictures of others only the heads. So all
  keep the same books, which picture lies where and who may still need it, and nobody
  has to be told.
- **The pictures lie in memory that all of them see**: `bytes_shared(n)`, a
  [byte list](03-language-tour.md#byte-lists) that a program and its copies have together.
- **For each row of blocks that is finished a copy sends eight bytes to each of the
  others**: which picture, how many rows. A block whose motion points below the rows that
  are there waits for the next message. That message is also what makes certain that the
  memory it speaks of has arrived.
- **A row is told when its edges are smooth**, and that is one row later, because the row
  below is predicted from it as it was before.

What comes out is the same to the bit, whoever decodes it. If a copy ends that should
not, `t.gone` says so, and the film player goes on with one process. Pictures only come
faster when several are given out before the first is waited for; `t.deep` says how
many. `team.can()` is false where programs cannot be copied: in JavaScript, and through
C on Windows. There a film is decoded by one.

## Decoding MPEG-2 and MPEG-1

`tools/video/mpeg2.omg`, 1,500 lines, has the same procs as `h264.omg`. MPEG-2 is what television and
DVDs were made in, and older camcorders; MPEG-1 came before it. It decodes what they use: pictures of
one or two fields, all kinds of motion, 8 bits in 4:2:0. What studios use, 4:2:2, and streams
in several layers are refused by name.

There is one thing that the standard leaves open: how exactly the transform is rounded. The film may
look a little different with every decoder, until the next picture that needs no other. This one
calculates with so many bits that about one sample in a thousand is 1 beside the exact formula, and none
more, which is far better than the standard asks for.

Television loses bits all the time, so a hole in a picture is no error here: it is filled with what was
there in the picture before, and `mpeg2.fault()` says what was missing. A picture of 1920x1080 takes
about 9.5 ms on one processor of a cloud machine.

## Decoding VP8

`tools/video/vp8.omg` decodes VP8, which WebM films had before VP9. A picture that
needs no others is the same as a WebP picture, so that half of it is shared with the
[drawing library](../tools/draw/README.md): `tools/draw/vp8.omg`.

```omg
import "vp8.omg" as vp8

alloc s := vp8.Stream()
alloc pic := s.decode(packet)       # {y, u, v}, or false when it is not to be shown
emit s.info()                       # as h264.info()
s.release(pic)                      # its memory can be used again
emit vp8.droppable(packet)          # no other picture is built from this one
```

It is smaller than H.264, but made of the same steps: guess a block from what is
around it or from another picture, add what the guess was wrong by, smooth the edges.
What is different:

- **One way of writing bits**, an arithmetic coder whose chances stand in the head of
  each picture. They do not change while the picture is read, so nothing has to be kept
  up to date, and the numbers of its rows can lie in up to eight streams.
- **Three pictures to build from**: the last one, a "golden" one and an "alternate"
  one. Each picture says which of the three it takes the place of. One that
  is never shown, only built from, is how VP8 does without B pictures.
- **Vectors in quarters of a pixel**, with a filter of six samples, or of two in the
  kinds of film that are for slow computers. They may point far outside: there the
  picture goes on with its last samples.

The standard is RFC 6386. Where it, libvpx and ffmpeg do not agree (what happens to
steps that are out of range, and to the golden and the alternate picture when they
change places) it does as libvpx, which nearly all films were made with. Samples whose
numbers do not fit into 16 bits, which no encoder writes, come out otherwise.

## Decoding VP9

`tools/video/vp9.omg` decodes VP9, which most films of the web are in. It is used as
`vp8.omg` is, but there is no `droppable`: a picture that no other one is built from
can still say how the blocks of the next one move.

| File | What it does |
| ---- | ------------ |
| `vp9.omg` | reads what is written: the head of a picture, how it is divided, how each block is guessed and what the guess is wrong by |
| `vp9guess.omg` | guesses blocks, from what is around them or from other pictures |
| `vp9turn.omg` | turns numbers into differences: cosines and sines of 4 to 32 samples |
| `vp9smooth.omg` | smooths the edges between blocks |
| `vp9wide.omg` | guesses blocks whose samples have 10 or 12 bits |
| `vp9tables.omg` | the numbers that the standard gives |
| `vp9team.omg` | the same with [several processors](#vp9-on-several-processors) |
| `steps.omg` | how large the steps of the numbers are, which AV1 took over from VP9 |

What is different from VP8:

- **Blocks of any size** from 64x64 down to 4x4. A calm sky is a few large blocks, and an
  edge many small ones.
- **It learns.** After each picture the decoder counts how often everything came, and
  changes the chances for the next one. A film has four sets of them to go on from.
- **Eight pictures to build from**, of which each picture names three. They may
  have another size, so a film can change its size without a new beginning.
- **Vectors in eighths of a pixel**, guessed from those of the blocks around and of the
  picture before, and four filters of eight samples.
- **Several pictures in one packet**, of which only the last is shown: that is how
  libvpx sends pictures that are only there for others to be built from.

Most of the time goes into loops that work on eight samples at once, as those of H.264
do. Numbers that are turned are two in one Int, 32 bits for each, as long as all of a block
together are small enough for that; the few blocks with larger ones go the way
that the standard describes, one number at a time. A block of 32x32 whose numbers are all in one
corner is turned only as far as they go.

It reads profile 0, 8 bits a sample, and profile 2, 10 or 12 bits, which HDR films of the web are in.
The other two, for films with more colour than half as much each way, are refused with an error.

Samples of 10 and 12 bits lie in the memory as two bytes each. They are still four in one
Int when they are smoothed and guessed, 16 bits for each. What `decode` gives is made for a screen: the same picture with
8 bits, rounded. The samples as they were are in `pic.exact`, until the next packet. `info()` says
which curve and colours a film has where VP9 can say it, but it can say little: that a film is HDR
stands only in the file around it, and [`film.omg`](#films-of-any-kind) hands it on as `track.curve` and
`track.primaries`.

### VP9 on several processors

`tools/video/vp9team.omg` shares a film as [AV1 does](#av1-on-several-processors), for the same reason: the chances with which a
picture begins are those with which another one ended. One process reads the bits and writes down what it
finds, and up to twelve others build the pictures from that, each every so-manieth row of squares of 64x64 samples. What the
two have in common is in `readers.omg`; what the reader writes down, and when a square can be built, in
`vp9.omg`, "several copies of the program".

- **A square is built when two more of the row above it are there.** Nothing in it is guessed from further to the right.
- **A row is smoothed when the one below it is built**, as that is guessed from its samples as they were before. It goes
  from square to square too, two behind the row above, so several rows are smoothed at the same time.
- **The rows of a picture are as they stay up to 16 above the next row of squares.** Blocks of later pictures that are
  guessed from further down wait.

What comes out is the same to the bit. The room for the pictures is made when the first one is there. Few films
make their pictures larger than that later; there `t.outgrown()` says why it failed, and the player goes on with one process.

## Decoding AV1

`tools/video/av1.omg` decodes AV1, which came after VP9 and in which large web sites send
more and more of their films. `av1film.omg` makes pictures of it as `vp9.omg` gives them, with a
byte for each sample, and that is what the player uses:

```omg
import "av1film.omg" as av1film

alloc make := av1film.Stream
alloc s := make()
alloc pic := s.decode(packet)       # {y, u, v}, or false when there is none to show
emit s.info()                       # as h264.info()
s.release(pic)                      # its memory can be used again
emit s.droppable(packet)            # true: no other picture needs what is in it
```

| File | What it does |
| ---- | ------------ |
| `av1.omg` | reads what is written: heads, how the picture is divided, how each block is guessed and what the guess is wrong by |
| `av1guess.omg` | guesses blocks from what is around them |
| `av1move.omg` | guesses blocks from other pictures: moved, scaled, turned or warped, and mixed in many ways |
| `av1turn.omg`, `av1steps.omg`, `av1waves.omg` | turn numbers into differences, in 16 ways for 19 sizes. `make_av1waves.omg` writes the last of them |
| `av1smooth.omg` | the filters that go over a finished picture |
| `av1grain.omg` | puts the grain of an old film on what is shown |
| `av1tables.omg` | the numbers that the standard gives |
| `av1show.omg` | makes of a finished picture what a player wants: one byte for each sample, with grain |
| `av1film.omg` | pictures for a player |
| `av1team.omg` | the same with [several processors](#av1-on-several-processors). `readers.omg` has what VP9 needs for that too |

What is different from VP9:

- **The chances change with every answer**, not only from picture to picture, and a question has
  up to sixteen answers, not two.
- **Many more ways to guess**: a block can be turned and scaled, overlap with its neighbours, be made of two
  guesses along a slanted line, of eight listed colours, or of a place in the same
  picture, which suits films of a screen. Colours can be guessed from the brightness.
- **Three filters after another**: one for the edges between blocks, one that follows the direction of
  what is there, and one that brings back what was lost, with settings for each part of the picture.
- **Smaller pictures inside.** A film may store its pictures narrower than they are, or smaller for a while.
- **Grain** is taken out before a film is packed and only described; the decoder makes new grain.

It reads everything that the standard describes, 8, 10 and 12 bits a sample and all ways to store
colours, but not "large scale tiles", which are for pictures that one walks around in. The player
shows films with 4:2:0 colours, which nearly all are, or none. With 10 or 12 bits it drops the lowest ones.
Films for screens with more light (HDR: the curves PQ and HLG, the colours of BT.2020) would look grey
and dull; [hdr.omg](#light-and-more-colours) works out their light and colours for a usual screen.
Of a film with several layers it shows the best one.

### AV1 on several processors

`tools/video/av1team.omg` is used like [`team.omg`](#on-several-processors), but it shares the work in another
way. In H.264 each copy of the program decodes pictures of its own. In AV1 the chances with which a picture
begins are those with which another one ended, so the bits of one picture cannot be read before those of the
other are. Reading them is a sixth to a quarter of the work, so one process, the one that has the film, does it alone, and the
copies build the pictures from what it finds:

- **The reader writes down what it finds** in memory that all see (`bytes_shared`): for each block how it is
  guessed and where it comes from, the numbers of its transforms, and the settings of the filters. It
  is up to four pictures ahead of the one that is waited for.
- **The builders take the picture in bands** of 64 or 128 rows, as large as the largest blocks, one after
  the other in turn. Each stays two such squares behind the band above, whose samples it guesses
  from, and looks at how far the reader is.
- **A band is filtered as soon as the one below it is built.** The filters look a few rows further down, so
  they go over the picture in bands that lie a little higher than the blocks.
- **A block that comes from another picture waits** until the rows that it needs are finished there. So the next
  pictures can be built while the first is not done.
- **Each two copies have a socket**, and tell each other with eight bytes how far they are. That message is
  also what makes certain that the memory it speaks of has arrived.

What comes out is the same to the bit. After a jump all copies stop in the middle of what they do and begin with
the same empty books again. A copy that finds one of the others gone ends, and the player goes on with
one process.

### Photos: AVIF

Many web sites send photos as AVIF files: one picture of AV1, or a grid of them, in the boxes of
an MP4 file. `tools/draw/heif.omg` reads the boxes, `tools/video/avif.omg` makes the picture, and
[OMG Pictures](../tools/apps/pictures/README.md) shows it:

```omg
import "avif.omg" as avif
import "../draw/heif.omg" as heif

alloc im := avif.decode(bytes, 0)        # [width, height, red, green, blue, alpha, red...]
alloc small := avif.decode(bytes, 96)    # a small copy that is in the file will do, if it has 96 pixels
emit heif.kind_of(bytes)                 # "AVIF", "HEIC" or "": the first bytes are enough
```

It knows all ways to store colours, also as green, blue and red without loss, 8, 10 and 12 bits, grids,
alpha, and pictures that come in several layers, and it turns, mirrors and cuts as the file asks for. Of a file
with a film in it, it shows the picture that stands for the film. A photo of 4000x3000 takes 1.3 seconds on one
processor, one that is busy with other things. What it has in common with [HEIC files](#photos-heic) is in
`tools/video/photos.omg`.

## Decoding H.265

`tools/video/h265.omg` decodes H.265, which is also called HEVC: iPhones and many other
phones and cameras write it, and films with [HDR](#light-and-more-colours) are mostly in it.
**Nothing else in OMG or OMG OS needs this decoder or comes with it built**, because
owners of [patents](#patents) sell licences for such programs. OMG Films starts a program
called `omg-films-hevc` for these films if there is one beside it or in `PATH`, and
otherwise says that it cannot show the pictures. To have it:

```sh
bin/omg --build tools/apps/films/hevc.omg omg-films-hevc
```

The decoder is used as those before, but its pictures have two bytes for each sample:

```omg
import "h265.omg" as h265

alloc s := h265.Stream()
s.set_config(track.config)          # the box hvcC of an MP4 file, the same in Matroska
alloc pic := s.decode(packet)       # {y, u, v, ys, cs, look}, or false
h265.narrow(pic.y, pic.look.depth - 8, bright)    # as bytes, into a list that is there
s.release(pic)
emit s.droppable(packet)
```

| File | What it does |
| ---- | ------------ |
| `h265.omg` | reads what is written: parameter sets, heads, the arithmetic coder, how blocks are divided and how they move |
| `h265guess.omg` | guesses blocks, from what is around them or from other pictures |
| `h265turn.omg` | turns numbers into differences: cosines of 4 to 32 samples, and sines of 4 |
| `h265smooth.omg` | smooths the edges between blocks, and adds what a square says to some of its samples |
| `h265tables.omg` | the numbers that the standard gives |

It is what H.264 became ten years later, and has in common with VP9 what both took from
it. What is different from H.264:

- **Squares of 16 to 64 samples** in place of macroblocks, divided in four again and again,
  and each part once more for its transform.
- **35 ways to guess a block from what is around it**, 33 of them along a slope.
- **Movement is often only pointed at**: a block says "as that one beside me" with a small
  number, and gets the vectors and pictures of it.
- **A second step after the smoothing** adds small offsets, chosen for each square, to samples
  of some brightness, or to those that are higher or lower than their neighbours.
- **Pictures can be decoded in parts**, as tiles or with a new beginning for each row. It
  is read here, but nothing is done at the same time yet.

It reads the profiles Main, Main 10 and Main Still Picture, and also 12 bits a sample and
pictures in black and white. The others are refused with an error: 4:2:2 and 4:4:4, more
bits, films of a screen, and layers for several views, of which it decodes the first.

A damaged packet raises an error, and the film can go on with the next one. What could not
be read of its picture shows what a picture before has there, because those that come
next are guessed from it.

As in VP9, four samples are worked out at once wherever they fit, and in the plain way of
the standard where they do not. The standard is ITU-T H.265, which anybody can read.

### Photos: HEIC

iPhones and many other phones save photos as HEIC files: one picture of H.265, or a grid of
them, in the boxes of an MP4 file. `tools/draw/heif.omg` reads the boxes, and
`tools/video/heic.omg` makes the picture:

```omg
import "heic.omg" as heic
import "../draw/heif.omg" as heif

alloc im := heic.decode(bytes, 0)        # [width, height, red, green, blue, alpha, red...]
alloc small := heic.decode(bytes, 96)    # a small copy that is in the file will do, if it has 96 pixels
alloc f := heif.File(bytes)
emit f.w, f.h, f.camera()                # without unpacking anything
```

It puts grids and overlays together ([`photos.omg`](../tools/video/photos.omg) does that for both kinds
of files), does the turning, mirroring and cutting that the file
asks for, reads alpha, and shows wide colours and HDR as a usual screen can. Of the
photos of phones that it was tried with, all came out as from libheif, which is what Linux
programs use, but for one or two of 255 steps. OMG Pictures shows such files with a program
of its own, for the same reason as above:

```sh
bin/omg --build tools/apps/pictures/heic.omg omg-pictures-heic
```

## Colours

A decoded picture is brightness in one plane and colour in two planes of a quarter
of its size. `tools/video/colour.omg` makes the red, green and blue of it:

| Proc | Does |
| ---- | ---- |
| `choose_for(info)` | Take the formula that the film names: BT.709 for HD, BT.601 for older television, and some rarer ones. If it names none, BT.709 from 1280 columns or 577 rows on, as other players take it. |
| `show(y, u, v, stride, x, y0, w, h, out, ow, oh)` | The part `w` x `h` at (`x`, `y0`) of a picture in any other size, as a byte list with blue, green, red and 0 for each pixel, which is how window servers take it. |
| `show_whole(b, w, h, out, ow, oh)` | The same for all of a picture whose planes follow one another in one byte list. |
| `show_planes(y, u, v, line, line2, ssx, ssy, w, h, out)` | All of a picture in its own size, which may have more colours than others: half as many as pixels only across, or as many. |
| `numbers(...)` | The same without another size, as `window_draw` takes it. |

A smaller picture is made of the means of what lies in each pixel, a larger one by
going evenly from one pixel to the next. In its own size eight pixels are worked out at
once: 1280x720 takes 3.1 ms on the computer [below](#how-fast-it-is), 5.4 ms if it is
shown in 1022x574, and 13.3 ms in 1920x1080. All 16.7 million colours that there can be are
at most 0.66 of 255 from what the formula says; 0.5 of that is rounding.

### Light and more colours

Numbers in films with HDR stand for much more light than those of others, and for stronger
colours; shown like others they are grey and dull. `tools/video/hdr.omg` makes of them what
a usual screen can show:

```omg
import "hdr.omg" as hdr

if hdr.other(info) { hdr.usual(pixels, ow * oh) }    # after colour.show
```

It knows the curves PQ (films from discs) and HLG (phones, television), and the colours of
BT.2020 and P3. White paper stays nearly white, and what is brighter is pressed together above it,
up to 1000 candelas for each square metre; its first lines say how. 1280x720 takes 3.6 ms.
65,536 random colours in each of four kinds were compared with `zscale` of ffmpeg: apart from
those with more light than that, all are at most 3 of 255 from it, and that only where it is
nearly black. The film is worked out with 8 bits a sample from here on, so in dark skies one may
see steps.

## Decoding AAC

`tools/video/aac.omg`, 2,000 lines of which a third are the
standard's tables, decodes the sound MP4 files nearly always carry:
AAC in its Low Complexity profile, at any sampling rate.

| Proc | Does |
| ---- | ---- |
| `set_config(bytes)` | Take the `esds` box of an MP4 sound track. |
| `decode(sample)` | Decode one sample: 1024 moments of sound, as a list `audio_write` takes. |
| `info()` | `{rate, channels, out_channels, sbr, block}` |
| `reset()` | Forget what came before, after a jump. |

AAC does not store the wave. It stores, for every 1024 moments, how
much of each pitch there is, as coarsely as the ear lets it get away
with. A block on its way through:

1. **Bits.** A block holds one element per channel or pair of
   channels. For each, the pitches are divided into some forty bands,
   and for every band the block says which of eleven code books its
   numbers are written in and how loud the band is.
2. **Numbers.** The values are read with the band's code book, in twos
   or fours, and scaled: a stored `n` stands for `n` to the power 4/3,
   times the band's loudness.
3. **Stereo.** Left and right are often nearly the same, so a band may
   store their sum and difference instead, or only one channel and a
   note of where between the two loudspeakers it sits.
4. **Noise.** A band that sounds like hiss is not stored at all, only
   how loud it is; the decoder makes up noise of that loudness.
5. **Shaping.** A sharp sound, a click or a consonant, would smear over
   its whole block. A small filter along the pitches undoes that; and
   where there are many sharp sounds the encoder switches to eight
   short blocks of 128.
6. **Back to a wave.** The inverse of the transform the encoder used
   (an MDCT) turns 1024 amounts of pitch into 2048 moments, each block
   overlapping half of the one before it, faded in and out so that the
   two halves add up. It is computed with a 512-point Fourier
   transform.

More than two channels (5.1 sound) are decoded and mixed down to two.

Unlike H.264, the arithmetic is floating point and the standard does
not pin down its rounding, so two correct decoders may differ in the
last bit of a sample. This one uses only `+ - * /` and `sqrt`, which
every processor rounds the same way, and works out its own sines for
the tables, so it gives the same samples through every back end.

## Decoding HE-AAC

HE-AAC is for files that have little room for sound: radio on the web, long films, speech. The AAC in it has half the sampling rate and
so only the lower half of the pitches. Beside it stand a few hundred bytes a second that say how to make the upper half. Version 2
goes on in the same way: there is one channel, and a few numbers say how to make two of it.

`aac.omg` plays the AAC inside and steps over the rest, so such a file sounds dull. `tools/video/heaac.omg` makes all of it.
**Nothing else in OMG or OMG OS needs this decoder or comes with it built**, because owners of [patents](#patents) sell licences for such
programs ([decision 69](adr/0069-the-high-tones-of-he-aac-are-left-out-of-builds.md)). OMG Music and OMG Films start a
program called `omg-sound-heaac` for these files if there is one beside them or in `PATH`. To have it:

```sh
bin/omg --build tools/audio/heaac.omg omg-sound-heaac
```

The decoder is used as `aac.omg` is, and gives 2048 moments for a sample, always for two channels:

```omg
import "heaac.omg" as heaac

heaac.set_config(esds_bytes)
alloc about := heaac.info()             # {rate, channels, out_channels, block}
alloc pcm := heaac.decode(sample)
```

What happens to a block, after `aac.omg` has made its 1024 moments:

1. **Bands.** A bank of filters cuts the sound into 32 bands of pitches, and each band into 32 slots in time.
2. **Copies** (`sbr.omg`). The upper bands become copies of lower ones; the file says which. What is a clear tone below is
   mostly hiss above, so each copy is made less tonal, as much as the file wants.
3. **Loudness.** For a few parts of the block and for each group of upper bands, the file says how loud it was in the original. The copies are
   brought to that, and get noise and single tones where the original had some that the copies lack.
4. **Two channels of one** (`ps.omg`, version 2). For 10, 20 or 34 groups of pitches the file says how much louder it is on one side,
   and how alike the two sides are. What is not alike is taken from an echo of the sound, made with a chain of filters.
5. **Back to a wave.** A bank with 64 bands makes sound of all of them, at twice the sampling rate of the AAC, or at the same rate if the file
   says so.

A block of 43 ms takes about 1 ms on one core of a cloud machine, with version 2 or without. After a jump the sound is right from the
second block on if the file is of version 1; the echo of version 2 needs up to five. A block that is damaged is silent above, or has
the same sound on both sides, until the file has said again what it needs. Blocks with 960 moments, which digital radio (DAB+) uses, are not decoded.

## How fast it is

Built with `omg --build`, on one core of a cloud machine with a 2.1 GHz Xeon, in
milliseconds a picture (`play --fast` prints these; the best of three runs):

| Video | Decoding, hard | Decoding, easy | Converting and drawing | ffmpeg decoding, hard and easy |
| ----- | -------------- | -------------- | ---------------------- | ------------------------------ |
| 640x360 | 5.3 | 2.9 | 2 | 1.1, 0.6 |
| 960x540 | 11 | 6.4 | 5 | 2.3, 1.5 |
| 1280x720 | 18 | 11 | 9 | 3.9, 2.4 |
| 1920x1080 | 39 | 26 | 19 | 8.3, 5.2 |

These are films of five seconds in the High profile, as `ffmpeg -c:v libx264 -crf
23` makes them: the hard ones from its source `mandelbrot`, which has fine detail
all over and moves everywhere, the easy ones from `testsrc2`. Before December 2026,
with one sample at a time and the compiler of then, the same films took 2.1 to 2.6
times as long.

`play` does everything in one process, so 1280x720 is about its limit at 30 pictures
a second. [OMG Films](../tools/apps/films/README.md) decodes in others, and on [several
processors](#on-several-processors). The same films on the same computer with one to
four copies, in milliseconds a picture (the best of four runs, with the copying of the
pictures; at 30 pictures a second there are 33 for each):

| Video | One | Two | Three | Four |
| ----- | --- | --- | ----- | ---- |
| 1280x720, hard | 19 | 9.8 | 6.7 | 5.6 |
| 1280x720, easy | 11 | 5.9 | 4.1 | 3.8 |
| 1920x1080, hard | 40 | 21 | 15 | 13 |
| 1920x1080, easy | 26 | 14 | 10 | 7.5 |

The computer has four processors, and with four copies nothing is left for the window
and the desktop, so the last column is what is there when they need little.

ffmpeg, on one core too, is four to five times as fast, with inner loops written by
hand in assembly for instructions that work on 32 bytes at once. The OMG decoder is
ordinary OMG; nothing in it is special to the compiler. What in the language and its
back end made it this fast helps every OMG program that loops over numbers
([04-pipeline.md](04-pipeline.md) shows the code): reading and writing lists and
shifts are compiled in line; each proc has a fast version that takes its numbers to be
Ints until one is not; the samples are kept in
[byte lists](03-language-tour.md#byte-lists), one byte each as in the file, where a
list spends sixteen; eight of them that are read side by side are one load; and a block
that is taken unchanged from an earlier picture is copied by `bytes_copy`.

VP8 and VP9, the same two sources at the quality of `ffmpeg -c:v libvpx -crf 23 -b:v 20M`
and `-c:v libvpx-vp9 -crf 23 -b:v 20M -cpu-used 4`, on one processor (the best of three to five
runs, in ms a picture):

| Video | Decoding, hard | Decoding, easy | ffmpeg decoding, hard and easy |
| ----- | -------------- | -------------- | ------------------------------ |
| VP8, 640x360 | 6.3 | 2.3 | 1.8, 0.9 |
| VP8, 1280x720 | 22 | 7.8 | 5.5, 2.7 |
| VP8, 1920x1080 | 42 | 16 | 9.7, 5.3 |
| VP9, 640x360 | 6.1 | 2.8 | 2.0, 1.0 |
| VP9, 1280x720 | 19 | 10 | 5.9, 3.3 |
| VP9, 1920x1080 | 37 | 24 | 11, 7.9 |
| VP9 with 10 bits, 1280x720 | 23 | 15 | 6.0, 4.3 |
| VP9 with 10 bits, 1920x1080 | 48 | 34 | 14, 11 |

VP8 is decoded by one processor only. [Several](#vp9-on-several-processors) share a film in VP9. The same films,
as the player uses them (the best of five runs, in ms a picture; those of 3840x2160 were made with `-crf 28 -b:v 30M -cpu-used 5`):

| Video | One | Two copies and the reader | Three | Four | Six |
| ----- | --- | ------------------------- | ----- | ---- | --- |
| 640x360, hard | 5.6 | 3.2 | 3.0 | 3.5 | 3.8 |
| 640x360, easy | 3.2 | 1.6 | 2.0 | 2.2 | 2.6 |
| 1280x720, hard | 18 | 8.1 | 8.5 | 8.0 | 8.4 |
| 1280x720, easy | 10 | 5.6 | 4.8 | 5.8 | 6.5 |
| 1920x1080, hard | 32 | 22 | 14 | 18 | 19 |
| 1920x1080, easy | 21 | 12 | 12 | 14 | 14 |
| 1920x1080, 10 bits, hard | 51 | 31 | 26 | 27 | 26 |
| 1920x1080, 10 bits, easy | 35 | 26 | 20 | 21 | 22 |
| 3840x2160, hard | 80 | 67 | 56 | 49 | 54 |
| 3840x2160, easy | 76 | 43 | 36 | 41 | 45 |
| 3840x2160, 10 bits, hard | 168 | 100 | 76 | 66 | 68 |
| 3840x2160, 10 bits, easy | 133 | 87 | 70 | 66 | 69 |

This computer has only four processors. The reader alone needs 13 ms a picture for the hard film of 1920x1080, which has 50 KB
in each: that is the limit with more of them. Five processes need 84 MB together for 1920x1080 and 236 MB for 3840x2160.

AV1 takes twice as long on one processor, and [several](#av1-on-several-processors) share it. Two seconds of the
same two sources from `ffmpeg -c:v libsvtav1 -crf 35 -preset 8`, and 60 pictures of three films from a camera
that people compare encoders with, as the player uses them (the best of three runs, in ms a picture;
dav1d on one processor):

| Video | One | Two copies and the reader | Three | Four | Six | dav1d |
| ----- | --- | ------------------------- | ----- | ---- | --- | ----- |
| 640x360, hard | 11 | 6.6 | 5.2 | 5.1 | 5.1 | 1.3 |
| 640x360, easy | 5.7 | 3.1 | 2.5 | 2.9 | 2.9 | 0.7 |
| 1280x720, hard | 43 | 22 | 18 | 16 | 17 | 4.3 |
| 1280x720, easy | 26 | 12 | 10 | 11 | 12 | 3.0 |
| 1920x1080, hard | 73 | 32 | 31 | 28 | 29 | 9.1 |
| 1920x1080, easy | 50 | 23 | 20 | 19 | 20 | 6.9 |
| `pedestrian_area`, 1920x1080 | 111 | 54 | 40 | 41 | 36 | |
| `crowd_run`, 1920x1080 | 142 | 70 | 47 | 45 | 45 | |
| `in_to_tree`, 1920x1080 | 81 | 37 | 36 | 31 | 29 | |

This computer has only four processors. The speed of the cloud machine changes by a third from hour to hour, so numbers of
different rows and tables are only roughly comparable. With more processors the reader is the limit: it alone needs
18 to 40 ms a picture for the last three. The player takes a copy for each processor, twelve
at most; a film of 1920x1080 needs about 130 MB for all of them together and 8 MB more for each.

When a film falls behind, the player leaves out pictures that no other one needs: in the last three films 37 to 43 of
60. Only when that is not enough it goes on at the next picture that needs no others.

In OMG OS, in QEMU with four processors, 16 pictures of `pedestrian_area` came 4.2 times as fast with six
copies as with one process, and were the same. QEMU imitates the processor there, so the
time itself says nothing about a real computer; nobody has measured it on one.

H.265, the same two sources with `-c:v libx265 -crf 25`, 60 pictures each (the best of five
runs on one processor, in ms a picture; ffmpeg the best of three):

| Video | Decoding, hard | Decoding, easy | ffmpeg decoding, hard and easy |
| ----- | -------------- | -------------- | ------------------------------ |
| 640x360 | 5.1 | 3.2 | 0.7, 0.5 |
| 1280x720 | 21 | 15 | 4.2, 3.2 |
| 1280x720, 10 bits | 24 | 16 | 5.7, 4.5 |
| 1920x1080 | 53 | 39 | 12, 9.4 |

Sound costs little next to that. A second of stereo at 48000 Hz
decodes in 22 to 26 ms, so playing it takes a fortieth of one core.

Run by the interpreter instead of built, decoding is about 250 times
slower.

## How it is tested

H.264 decoding is exact, so the referee is another decoder. For every
test clip, `ffmpeg -f framecrc` gives a checksum of each decoded
picture, and `mp4info --frames` must print the same numbers.
`tests/video.sh` does this for five small clips that are checked in
with their expected checksums (ffmpeg is not needed to run the tests):
Baseline, Main and High profile, both ways of coding the bits, files
and raw streams. While the decoder was written the same comparison ran
over sixty clips: some fifty made to exercise one feature each (several
reference pictures, several slices, every block size, cropped sizes,
very low and very high quality, the deblocking filter off and with its
settings changed, intra refresh, B pictures with and without others
built from them, fades, both ways of deriving motion, the encoder's
alternative quantisation weights, every speed setting of the encoder
from `ultrafast` to `placebo`), and five files from the web, 640x360 to
1920x1080. All matched ffmpeg on every picture.

Since then 160 more clips, with settings picked at random, are compared after every
change of the decoder, and seven of them are checked in: 179 small mistakes were put
into the decoder one at a time, and these seven noticed every one that the 160 did
([how](../tests/video/README.md)). The rest of the mistakes, 20, changed nothing that
can be seen, or are in what x264 never writes.

x264 does not write everything. Of the 195 films that the makers of the standard collected for such tests
(as far as ffmpeg's own tests use them), 169 come out as from ffmpeg and 26 are refused with an error that names the
reason: colour at more than 4:2:0, more than 8 bits, slice groups, switching slices. Films
[made at random](../tests/video/README.md#pictures-made-of-two-fields) mix pictures of one field and of two, which no encoder at hand does:
1,200 of them came out as from ffmpeg, and so did 237 interlaced ones of x264. 17 small ones are checked in.

MPEG-2 and MPEG-1 were compared in the same way: 1,000 films [made at random](../tests/video/README.md#mpeg-2-and-mpeg-1)
have the same pictures as from an ffmpeg that was repaired in three places and has our transform. With its own transform,
no sample of 240 films was more than 1 beside; and no sample of 800 pictures of its encoder more than 2, with ffmpeg as it is. Of recordings,
every packet, its time and the first one after a jump are as ffprobe finds them, and 166 films of the official set
come out the same when they are put into a `.ts` file. Recordings with lost, wrong and added pieces are read to
their end, 1,600 of them right before this was checked in.

VP8 is just as exact. The 17 test films of the standard come out as from ffmpeg, and
so do films made at random that use all of the format, which an encoder does not
([`tests/video/vp8/make.py`](../tests/video/README.md#vp8)); these are compared with
libvpx. They found two mistakes that the official films had not shown. 27 tiny ones
are checked in. Of 1,500 small mistakes put into the decoder, one at a time, 1,314
changed a picture of some random film, and these 27 notice all of those.

VP9 was compared in the same way: the 159 films of libvpx's own tests that are of profile 0
and nearly 2,000 random ones, which come out as from libvpx, but for one random film in 20
that has numbers of more than 16 bits. 31 tiny ones are checked
in; 1,600 small mistakes were tried, and the suite notices every one of the 1,463 that changed
anything at all.

With 10 and 12 bits, 7,400 random films and films of libvpx's encoder come out as from libvpx, and
so do its two official test films. The exceptions are random films with numbers that no film may have, of more than 20 bits.
Nine tiny ones are checked in, chosen as before: of 1,000 small mistakes put into what is only for them, 909 are noticed,
4 never come to an end, and 87 change no picture.
Six million edges made at random are smoothed as the formula of the standard does it, one sample at a time.
With several processors, 1,372 of 1,423 random films, 900 damaged ones and 12 large ones of up to 3840x2160 came out the same as with
one; in the other 51 the pictures become larger than the first, which the player decodes alone.
This also showed a mistake with 8 bits: when a film changed its size by so little that the number of its blocks
stayed, the decoder kept what it knew of their segments. Two random films of 10,000 have that.

AV1 was compared with dav1d: 120 films of libaom, SVT-AV1 and rav1e with many settings, among them 16 of
libaom's own tests, are the same in every sample, and so are 23,500 films
[made at random](../tests/video/README.md#av1), also in libaom's own decoder. 13 small films of encoders
and 97 tiny ones made at random are checked in. With several processors, 121 films came out the same as with one, in three
ways to share them. More than 3,000 damaged ones ended with an error that the decoder knows or
in a picture, and 400 of them were decoded twice and came out the same. The quick way for most
blocks and the exact one for those with very large numbers agree on 800,000 blocks made at random.

The window is tested on Linux with Xvfb, an X server that draws into
memory, when it is installed: a program opens a window, draws, polls
and closes, and the player plays a clip to its end. On Windows the
same checks run against the real desktop.

AAC decoding is not exact, so the comparison with ffmpeg allows for
the last bit: over 45 files, no sample of `aacinfo --all` differed
from ffmpeg's by more than 1. Those were thirty-four made for the
purpose (twelve sampling rates from 8000 to 96000, bit rates from 16
to 256 thousand a second, one, two, three, six and eight channels,
each coding tool switched on and off), streams from the standard's own
conformance set, and files from the web. Two small clips are checked
in with the checksums this decoder gives for them, and `tests/video.sh`
checks that the interpreter, the machine code, the C and the
JavaScript all reproduce those exactly. Not met in any of those files:
noise substitution in a band that is also coded as sum and difference,
and a channel layout described inside the stream.

HE-AAC was compared with ffmpeg 6.1 and with Fraunhofer's own decoder (fdk-aac 2.0.2): 71 files of the standard's conformance set, 12 of
Fraunhofer's encoder, and about 1,000 [made at random](../tests/video/README.md#he-aac), which use everything the format allows. ffmpeg had to be
changed in twelve places first, because it differs from the standard or from Fraunhofer's decoder there. Then all files came out the same but for a dozen of
the random ones, which make a band without any sound up to 100,000 times louder, and the rounding of ffmpeg's numbers with it.
36 small ones are checked in.

The sound builtins are tested like the window: with PulseAudio
installed, the tests start a server of their own that plays into
nothing, and a program writes two seconds of sound, watches the count
arrive at exactly that, pauses and goes on; the player plays a clip
with sound, and a file with sound only. While they were written, what
came out of the server was recorded and compared sample by sample
with what went in, on PulseAudio, on PipeWire, and for the Windows
side under Wine. They have not been run on a machine with real
loudspeakers, or on Windows itself: that sound and picture are in step
to the ear is measured (the picture is within a few milliseconds of
the count) but not heard.

## Patents

Many formats for pictures and sound use inventions that somebody has patented, and some
owners want to be paid for programs that read these formats. The decoders here were
written for OMG from the descriptions of the formats. That says nothing about patents,
and neither does the licence of OMG. This is what we found in December 2026. It is no
advice, and patents differ from country to country, so ask somebody who knows the law
before you sell or give away a product with these decoders.

| Format | What is said about it |
| ------ | --------------------- |
| H.264 | [Via LA](https://www.via-la.com/licensing-programs/avc-h-264/) sells licences for programs too. For each company the first 100,000 decoders and encoders a year cost nothing, the next ones 0.20 dollars each. A [list that volunteers keep](https://meta.wikimedia.org/wiki/Have_the_patents_for_H.264_MPEG-4_AVC_expired_yet%3F) says that the last patents have ended everywhere but in Brazil, Malaysia and the United States, there in 2030 and 2031 |
| MPEG-2 | [Via LA](https://www.via-la.com/licensing-2/mpeg-2/mpeg-2-patent-list/), which sells the licences, writes that patents are only active in Malaysia. The last one of the United States [ended in February 2018](https://gigazine.net/gsc_news/en/20180215-mpeg2-patent-expired) |
| H.265 | Several groups of owners sell licences. One of them, [Access Advance](https://accessadvance.com/licensing-programs/hevc-advance/), [writes](https://www.businesswire.com/news/home/20260121430948/en) of more than 29,000 patents. By [its overview](https://accessadvance.com/wp-content/uploads/2025/07/HEVC-Advance-Program-Overview-July-2026.pdf) of July 2026 it licenses decoders in "devices, software or through Cloud Based Services", and a program that is sold costs up to 1.33 dollars each. We found nothing there about programs that are given away. So neither OMG nor OMG OS comes with this decoder built |
| VP8, VP9 | Google, which made them, [gives its own patents away](https://www.webmproject.org/license/additional/) for the programs that Google distributes. OMG's decoders are other programs. [Sisvel](https://sisvel.com/licensing-programmes/audio-and-video-coding-decoding/video-coding-platform) sells licences for patents of 18 other owners that it says VP9 needs |
| AV1 | The [companies that made it](https://aomedia.org/license/patent-license/) give their patents free of charge to everybody who gives his own in return, does not sue over AV1, and puts the text of that licence beside the program. So [it lies beside OMG's decoder](../tools/video/AV1-PATENTS.txt), unchanged, and is on every disk of OMG OS. Give it away too with any program that has this decoder in it. Sisvel sells [licences for AV1](https://sisvel.com/licensing-programmes/audio-and-video-coding-decoding/video-coding-platform-av1) too, for patents of others, for products that are sold to people |
| AAC | [Via LA](https://www.via-la.com/licensing-programs/aac/) sells licences for it too. By [Wikipedia](https://en.wikipedia.org/wiki/Advanced_Audio_Coding#Licensing_and_patents) those who make decoders need one, and the last patent on its list for the plain format ends in 2028. Others say that the patents for AAC-LC, the only kind that is decoded here by default, have [ended in the United States](https://en.wikipedia.org/wiki/Fraunhofer_FDK_AAC) |
| HE-AAC | The same licence of [Via LA](https://www.via-la.com/licensing-programs/aac/) is for both versions of it. It is needed by "manufacturers or developers of end-user encoder and/or decoder products", and costs up to 0.98 dollars each. A [volunteer sorted its list](https://forum.doom9.org/showthread.php?p=2027886) in February 2026 by the day on which the patents end, as far as they may be about version 1: the last ones of the United States in December 2028, one in Brazil in 2035. We checked neither that nor which of them a decoder needs. Ubuntu's copy of Fraunhofer's library refuses HE-AAC. So neither OMG nor OMG OS comes with [this decoder](#decoding-he-aac) built |
| AC-3, E-AC-3 | The last patents are reported to have ended in [March 2017](https://gigazine.net/gsc_news/en/20170321-ac-3-patent-expired) and in [January 2026](https://www.phoronix.com/news/Dolby-Digital-Plus-E-AC3-2026) |
| MP3 | Its owners [stopped selling licences](https://www.iis.fraunhofer.de/en/ff/amm/consumer-electronics/mp3.html) in April 2017 |
| MP2 | We found no word of an owner about it alone. The [programme for MPEG audio](https://www.sisvel.com/licensing-programmes/legacy-programs/mpeg-audio/) has ended, and [Wikipedia](https://en.wikipedia.org/wiki/MPEG-1_Audio_Layer_II) calls its patents expired |

Some systems leave such decoders out: Fedora [took H.264, H.265 and VC-1 out](https://www.phoronix.com/news/Fedora-Disable-Bad-VA-API)
of its graphics drivers in 2022. Each decoder here is a few files of its own, and
`tools/video/decoder.omg` and `tools/audio/packets.omg` are the places that name them.

## What is not there

- **Films without combs.** The two fields of an interlaced picture are shown together,
  though they are from different moments.
- **The rest of television and discs**: program streams (`.mpg`, `.vob`), H.265 in a `.ts`
  file, teletext, MPEG-2 in 4:2:2.
- **The rarer kinds of H.264.** More than 8 bits a sample, and colour at full
  resolution (4:2:2 and 4:4:4) are refused by name: `h264: only 8-bit video is
  supported`. So are a few features of the Baseline and Extended
  profiles that hardly any encoder uses (slice groups, data
  partitioning, switching slices).
- **Speed for large pictures.** See [above](#how-fast-it-is): beyond
  1280x720 `play` shows only a part of the pictures, and gives up the sound when
  they fall too far behind it. OMG Films gets to 1920x1080.
- **Other codecs.** `film.open` reads the file and
  names the codec; nothing decodes it.
- **Other sound.** DTS tracks are named and not played, and `play` knows
  only AAC. Of AAC, the Main, SSR and LTP profiles are refused by name. HE-AAC,
  which low bit rate files use, carries its top octave in an extra
  layer that is decoded only if somebody has [built the program for it](#decoding-he-aac). Otherwise such a
  file plays at half its sampling rate, sounding dull; `play` always plays it so.
- **Sound without a sound server.** On Linux the runtime speaks to
  PulseAudio or PipeWire; a machine with neither (bare ALSA) plays
  the pictures only.
- On Windows the video stops while the window is being dragged or
  resized, and goes on when the mouse is let go.
