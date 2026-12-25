# The OMG desktop

Windows, sound and applications as ordinary OMG programs. They run on
Linux and on [OMG OS](../os/README.md), where they are going to take the
place of the desktop inside the kernel. Why it is
built this way: [ADR 4](../../docs/adr/0004-the-desktop-is-programs.md).
What comes next: lane G of the [backlog](../../BACKLOG.md).

| Path | What it is |
| ---- | ---------- |
| [`server/`](server/) | The window server |
| [`x11.omg`](x11.omg) | For programs that `window_open` is too little for: a connection to the window server, and the calls to use it |

## The window server

```sh
bin/omg --build tools/desktop/server/server.omg omg-desktop
bin/omg --build tools/browser/browser.omg browser
./omg-desktop --window --run ./browser
```

That opens a window with a desktop in it, and the web browser on that
desktop. When it starts, the server prints a line such as

```
DISPLAY=:20 XAUTHORITY=/run/user/1000/omg-desktop/display-20
```

Programs that are started with these two variables open their windows
there. Any OMG program that uses `window_open`
([docs/10-video.md](../../docs/10-video.md)) will do, built with
`omg --build` or run by `omg`; it does not have to know about the
desktop.

| Option | |
| ------ | - |
| `--window` | Show the screen in a window |
| `--screen` | Use the whole screen of the machine: `/dev/fb0`, and the mouse and keyboard in `/dev/input` |
| | With neither, the picture stays in memory, which is for tests |
| `--size WxH` | How large the screen is, 1024x768 unless said otherwise. With `--screen` the machine decides |
| `--layout NAME` | What is printed on the keys: `us`, `gb`, `de` or `fr` |
| `--display N` | The number of the display; the first free one from 20 on |
| `--script FILE` | Take mouse and keyboard from a file. [`script.omg`](server/script.omg) lists the steps |
| `--run COMMAND ...` | Start this program too. Must come last |
| `--session COMMAND ...` | The same for the program that the desktop is there for, its shell. It is started again when it crashes, and when it ends with 0 the server ends too. Must come last |

**With the mouse:** drag a title to move a window, an edge or a corner to
give it another size, and click the title twice to fill the screen or
come back. **With the keyboard:** Alt+Tab goes to the window used before,
and further back while Alt stays down; Alt+F4 closes; Alt+F10 fills the
screen or comes back. Inside a window (`--window`) the desktop around it
may keep some of these for itself.

**On a bare screen** (`--screen`) there must be no other desktop, and the
user has to be allowed to open `/dev/fb0` and `/dev/input/event*`; on
Linux that is `root`, or the groups `video` and `input`. On OMG OS
nothing is needed, and Ctrl+Alt+Backspace ends the server and brings the
kernel's own desktop back.

### How it works

The server answers the part of the X11 protocol that the runtime of a
built OMG program uses (`src/runtime/x64/linux.omg`), on a socket in
`/tmp/.X11-unix`, where programs look for it. It is one process with one
loop around `tcp_poll`.

| File | |
| ---- | - |
| `server.omg` | Options, the loop, starting programs |
| `wire.omg` | Numbers in byte lists, atoms, replies, events, errors |
| `peers.omg` | The connections: what has come in, what is still to go out |
| `requests.omg` | The greeting and every request |
| `windows.omg` | Where windows are, what lies on what, which has the keyboard, and the picture made of them all |
| `frames.omg` | Title bars, buttons, pointers, drawn with [`tools/draw`](../draw/README.md) |
| `screen.omg` | The picture on the screen and which parts of it changed |
| `input.omg` | Who hears of a key or a click; dragging; shortcuts |
| `keyboard.omg` | Keyboard layouts |
| `clipboard.omg` | Copy and paste |
| `output.omg` | Where the picture goes and the input comes from |
| `devices.omg` | A bare screen, mouse and keyboard, as files with Linux's formats |
| `script.omg` | The user made of text |

- Every window has a picture of its own in memory. Only the parts of the
  screen that changed are put together again, at most once every 8 ms,
  starting from the topmost window that covers the whole part.
- A text that was copied is fetched from its program at once, so it can
  still be pasted when that program has ended.
- A program can do no harm to the others. An error while handling its
  requests ends its connection only; what it may use of memory, windows
  and names is limited; one that does not read what it is sent is cut
  off; and it cannot look into the windows of another, change them, send
  them keys, or watch what is typed.
- Programs have to know a secret, which the server writes to a file that
  only its own user can read and deletes when it ends.

### For a shell

A bar, a launcher or a pager uses `x11.omg` and the conventions that
desktops on X11 share (EWMH):

- `_NET_WM_WINDOW_TYPE` with `_DOCK` or `_DESKTOP` makes a window a bar
  above the others or a background below them, without a frame.
  `_NET_WM_STRUT` keeps room free for a bar.
- The root window tells about the rest: `_NET_CLIENT_LIST`,
  `_NET_ACTIVE_WINDOW`, `_NET_WORKAREA`. Whoever watches it hears of
  changes. Titles and states are properties of each window.
- Messages ask for something: `_NET_ACTIVE_WINDOW`, `_NET_CLOSE_WINDOW`,
  `WM_CHANGE_STATE` to minimise, `_NET_WM_STATE` for the full screen and
  as large as it goes.
- `x11.grab_key` hears of a key whatever window is in front, but not of
  one that types something unless Ctrl, Alt or the logo key is held. As
  long as such a key stays down, its owner hears of all others too, and
  the window in front of none.
- `x11.bare` makes a window without a frame that lies over the others and
  is in no list, for a menu. It gets the keyboard only when it asks with
  `_NET_ACTIVE_WINDOW`, and hears that it lost it (`x11.FOCUS`) when the
  user goes elsewhere.

`tests/desktop/protocol.omg` does all of this and is a good example.

### Limits

- Linux and OMG OS only. `--screen` was tried on OMG OS in QEMU and with
  made-up devices on Linux, never on the console of a real Linux machine
  or on real hardware. It needs 32 bits for each pixel.
- With `--screen`, a mouse or keyboard that is plugged in later is not
  noticed, and touchpads and touch screens that say where the finger is,
  not how it moved, do nothing.
- Other people's X11 programs do not run on it: there are no windows
  inside windows, no drawing by the server, no fonts and no extensions.
- As on X11, every program that is let in can see the titles of all
  windows, read the clipboard, and ask for a window to be closed.
- One screen, at one size that is set at the start, 96 dots to an inch.
- Four keyboard layouts, and no dead keys: `´` followed by `e` is two
  characters.

### Speed

`window_draw` in a loop from one built program, December 2026, on 4
processors of a shared cloud machine, no KVM, compared with Xvfb, the X
server written in C that is used for tests. Lowest and highest of five
and of two runs:

| Window | OMG | Xvfb |
| ------ | --- | ---- |
| 320 x 200 | 4,557 to 5,270 pictures a second | 5,030 to 5,149 |
| 800 x 600 | 438 to 569 | 619 to 633 |
| 1000 x 700 | 322 to 389 | 452 to 455 |

With nothing to do it uses no processor time that could be measured in
five seconds, and 5 MB of memory at 1024 x 768.

Tests: `tests/run.sh desktop`.
