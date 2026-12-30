# The OMG desktop

Windows, sound and applications as ordinary OMG programs. They run on
Linux and on [OMG OS](../os/README.md), where they are going to take the
place of the desktop inside the kernel. Why it is
built this way: [ADR 4](../../docs/adr/0004-the-desktop-is-programs.md).
What comes next: lane G of the [backlog](../../BACKLOG.md).

| Path | What it is |
| ---- | ---------- |
| [`server/`](server/) | The window server |
| [`shell/`](shell/) | Bar, launcher, background and messages |
| [`reader/`](reader/README.md) | The screen reader: says what is on the screen, with the voice of [`tools/speech`](../speech/README.md), and writes it on a [Braille](../braille/README.md) display |
| [`settings.omg`](settings.omg) | What the user wants: read by the server and the shell, written by [`tools/apps/settings`](../apps/settings/README.md) |
| [`usr/`](usr/) | The desktop's part of `/usr` on OMG OS: its programs for the launcher with their pictures, and the service that starts it |
| [`icons/`](icons/make_icons.omg) | Draws those pictures |
| [`x11.omg`](x11.omg) | For programs that `window_open` is too little for: a connection to the window server, and the calls to use it |
| [`notify.omg`](notify.omg), [`notify-send.omg`](notify-send.omg) | Messages to the user, from a program or a script |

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
| `--login` | Listen for requests to lock before sleep. Only the [login service](../login/README.md) starts the server this way |
| | With neither, the picture stays in memory, which is for tests |
| `--size WxH` | How large the screen is, 1024x768 unless said otherwise. With `--screen` the machine decides |
| `--layout NAME` | What is printed on the keys: `us`, `gb`, `de` and [many more](#keyboards). One in the [settings](#settings) goes before |
| `--reader PROGRAM` | What reads the screen aloud when the user wants it: `omg-reader` beside the server, unless said otherwise. With options in one argument: `"./omg-reader --log said"` |
| `--usb DIR` | Where Braille displays are looked for, for tests ([how](../../tests/braille/README.md)). Without it that is the system with `--screen`, and nowhere otherwise |
| `--aloud on`, `--aloud off` | Write that into the settings first. The [login](../login/README.md) uses it: who had the login screen read aloud goes on that way |
| `--display N` | The number of the display; the first free one from 20 on |
| `--script FILE` | Take mouse and keyboard from a file. [`script.omg`](server/script.omg) lists the steps |
| `--run COMMAND ...` | Start this program too. Must come last |
| `--session COMMAND ...` | The same for the program that the desktop is there for, its shell. It is started again when it crashes, and when it ends with 0 the server ends too. Must come last |

**A new window** goes to the middle of the screen, or to the free place
next to it when others are there. Without a free place it goes on the
others, so that the beginnings of their titles stay in sight.

**With the mouse:** drag a title to move a window, an edge or a corner to
give it another size, and click the title twice to fill the screen or
come back. **With the keyboard:** Alt+Tab goes to the window used before,
and further back while Alt stays down; Alt+F4 closes; Alt+F10 fills the
screen or comes back; Alt+F9 minimises. Alt+F7 moves the window and
Alt+F8 changes its size, both with the arrows (with Shift in small
steps) until Enter, or Escape to take it back. The logo key with the
arrows left and right puts a window into that half of the screen, up
makes it as large as it goes, and down brings it back. Inside a window
(`--window`) the desktop around it may keep some of these for itself.

### For eyes, ears and hands

All of this is in the [settings](#settings) too, on the page
"Accessibility", works at the login screen and on a locked one, and is
off until somebody wants it.

| | |
| - | - |
| Contrast | Few and strong colours, light or dark, in all programs with the [toolkit](../ui/README.md) and on [web pages](../../docs/11-browser.md) |
| Logo + `+`, `-` | The magnifier: the screen up to eight times as large. What is seen moves along with the pointer, and with what the keyboard is at. The logo key and the wheel do it too, Logo + `0` ends it |
| Logo + Alt + S | The [screen reader](reader/README.md), which has keys of its own |
| Shift, Ctrl and Alt one after the other | Pressed alone they count for the next key, pressed twice until the third time |
| The number pad as a mouse | While Num Lock is off, as it is at the start for whoever has chosen this. For everybody else it is on. 5 is a click, `+` two of them, `0` holds the button down and `.` lets go; `/ * -` say which button |
| Keys that bounce | A key that goes down again too soon does not count |

Everything can be done without a mouse. What the shell shows is reached
with the keys [below](#the-shell), and what a program shows with those of
the [toolkit](../ui/README.md#the-keyboard).

**A program that does not answer:** when somebody types or clicks in a
window, or closes it, its program is asked whether it is still there.
After five seconds without an answer the window turns pale and its title
says so, and the [shell](#the-shell) offers to end the program. When the
program answers again, all of that is gone. A program that nobody uses is
not asked.

### Keyboards

There are 118, by these names:

| | |
| - | - |
| English | `us`, `us-intl` (with dead keys), `us-dvorak`, `us-colemak`, `gb` |
| West | `de`, `de-nodead` (without dead keys), `ch`, `ch-fr`, `fr`, `be`, `nl`, `ca`, `es`, `es-cat` (Catalan), `latam`, `pt`, `br`, `it`, `mt`, `ie` |
| North | `dk`, `no`, `se`, `fi`, `is`, `fo`, `ee`, `lv`, `lt` |
| East and south | `pl`, `cz`, `sk`, `hu`, `ro`, `si`, `hr`, `ba`, `al`, `tr`, `az`, `tm`, `uz` |
| Africa and the Pacific | `ng-ha`, `ng-ig`, `ng-yo` (Hausa, Igbo, Yoruba), `gh`, `ml`, `sn`, `tg`; `mi` (Māori), `haw` |
| Of no country | `eo` (Esperanto) |
| Greek, Cyrillic, Caucasus | `gr`; `bg`, `ru`, `rs`, `ua`, `by`, `mk`, `kz`, `kg`, `tj`, `mn`; `am`, `ge` |
| From right to left | `ara`, `ir` (Persian), `af` (Dari), `af-ps` (Pashto), `pk` and `in-ur` (Urdu), `ku` (Sorani), `ug` (Uyghur); `il` (Hebrew), `syc` (Syriac), `dv` (Dhivehi), `nqo` (N'Ko) |
| South Asia | `in-hi`, `in-hi-phonetic`, `in-mr`, `np`, `bd`, `in-bn`, `in-bn-probhat`, `in-as`, `in-pa`, `in-gu`, `in-or`, `in-ta`, `in-te`, `in-kn`, `in-ml`, `in-mni` (Manipuri), `in-sat` (Santali), `lk`, `bt`, `bo` (Tibetan) |
| Southeast Asia | `th`, `la`, `kh`, `mm`, `mm-shn`, `mm-mnw` (Shan, Mon), `jv` (Javanese) |
| Others | `zgh` (Tamazight), `iu` (Inuktitut), `chr` (Cherokee) |
| With an [input method](../typing/README.md) | `cn` (Chinese, by pinyin), `tw`, `tw-pinyin` (the same in traditional characters, by zhuyin and by pinyin), `jp`, `jp-us` (Japanese), `kr` (Korean), `vn`, `vn-vni` (Vietnamese, Telex and VNI), `et` (Amharic, Tigrinya), `in-ta99` (Tamil99) |

- **Dead keys**: `´` writes nothing, and `e` after it becomes é. Two of
  them go onto one letter (΄ ¨ ι is ΐ). With Space, or pressed twice, the
  mark is written alone; Backspace and Escape take it back; before a
  letter that it does not go onto, both are written. On `us-intl` the
  keys with ' and " go onto vowels and c (ç) only, so "it's" and "don't"
  need no Space.
- **A second alphabet**: all from Greek on have one. They have the letters of `us` too, and start
  with them, because names and passwords mostly need those. The logo key
  with Space goes to the other alphabet and back, and so does a click on
  the sign in the bar that says which one is on (ABC or РУС). Shortcuts
  are always those of `us`: Ctrl+C is on the same key in both. A locked
  screen begins with the letters of `us` as well.
- **More than a letter to a key**: an Arabic keyboard has one that writes لا,
  and a Khmer one some for two vowels. Shift or AltGr and Space write the
  sign that keeps two letters apart in Persian, Hindi and others. In Khmer
  Space alone writes the end of a word, which nobody sees and where a line
  may break; Shift and Space write a space.
- **An input method** is changed to in the same way, and on keyboards of
  Japan and Korea with 半角/全角, カタカナ/ひらがな and 한/영. The server only
  says that it is on (`_OMG_KEYBOARD`); each program turns the letters into
  text itself.
- **Caps Lock** is for letters only, and for all of them: é becomes É,
  also where Shift makes a 2 of that key.

All of that happens in the server, and every program has it without
doing anything: a composed letter arrives as a key of its own, one that
no real keyboard has. In scripts a character is typed wherever it is;
`key dead_acute` presses a dead key, and `key #30` the key that Linux
gives this number, whatever is on it.

`layouts.omg` and [`marks.omg`](marks.omg) are made from the tables of
X11 by [`make_layouts.omg`](server/make_layouts.omg). Another keyboard is
one more line there, and its title in `keyboard.omg`.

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
| `places.omg` | Where a new window goes: beside the others, or so that their titles stay in sight |
| `input.omg` | Who hears of a key or a click; dragging; shortcuts |
| `pulse.omg` | Which programs do not answer |
| `hands.omg` | Shift and its like one after the other, the number pad as a mouse, keys that bounce |
| `zoom.omg` | The magnifier |
| `reader.omg` | What the screen reader may know, and nobody else |
| `keyboard.omg` | What the keys write, with [`compose.omg`](compose.omg) for dead keys |
| `layouts.omg` | The keyboards, written by `make_layouts.omg` |
| `clipboard.omg` | Copy and paste |
| `selections.omg` | Other things that go from one program to another, such as what is dragged |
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
  them keys, watch what is typed, or see the screen (but for [the one with
  the key Print](#for-a-shell)). What programs tell the screen reader
  can only be read by the one that the server started, and only that one
  may type for the user, who may have nothing but the keys of a Braille
  display.
- Programs have to know a secret, which the server writes to a file that
  only its own user can read and deletes when it ends.

### For a shell

[`shell/`](#the-shell) is one. A bar, a launcher or a pager uses `x11.omg` and the conventions that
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
- `x11.keyboard` says which keyboard it is, whether its second alphabet
  is on, and Caps Lock (`_OMG_KEYBOARD`); `x11.alphabet` changes the
  alphabet.
- `x11.grab_key` hears of a key whatever window is in front, but not of
  one that types something unless Ctrl, Alt or the logo key is held. As
  long as such a key stays down, its owner hears of all others too, and
  the window in front of none.
- `x11.grab_key_and_wait` is the same, and all keys after one that it hears
  of wait until `x11.key_done`. The shell does that with the logo key: a name
  typed right after it is for the launcher, also when that takes a moment to
  open. After 5 seconds without a sign of the program the keys go on, and
  after 30 when it has said `x11.key_heard`.
- `_OMG_SILENT` is a property of a window: 0 when its program answers;
  otherwise how often the user has tried to close it since, and one more.
  `_OMG_PROCESS` has the numbers of the process and of the user that hold
  the connection, as the system told the server. No program can write
  either. `_OMG_GIVE_UP` closes the connection of a program that does not
  answer, and so all of its windows; one that answers loses nothing.
- `x11.screen_picture` is the screen as it was when the user pressed the
  key Print, without the pointer. The server gives it only to the program
  that has asked for that key with `x11.grab_key`, the shell, and only once:
  when the lowest row was read it is gone, and after a minute in any case,
  because a shell can be waiting for a slow disk. `_NET_FRAME_EXTENTS` says how wide the
  frame of a window is on each side.
- `x11.awake` (`ForceScreenSaver` in the protocol, as film players everywhere send it)
  says that somebody watches though nothing is touched: the minutes in `_OMG_IDLE`,
  after which the shell locks the screen, begin again. A window that fills the
  screen has the same effect as long as it is in front.
- A pointer that is made of an empty picture is not seen, which is how programs on X11
  hide it: `x11.pointer(x, id, "none")`. Pictures that programs keep in the server
  (pixmaps) are good for nothing else.
- `x11.bare` makes a window without a frame that lies over the others and
  is in no list, for a menu. It gets the keyboard only when it asks with
  `_NET_ACTIVE_WINDOW`, and hears that it lost it (`x11.FOCUS`) when the
  user goes elsewhere.

`tests/desktop/protocol.omg` does all of this and is a good example.

### For any program

A program that uses `x11.omg` for a window of its own can take part in
the question whether it still answers: it adds `_NET_WM_PING` to the
window's `WM_PROTOCOLS`, and calls `x11.answer_ping` for a message that
says so, in the loop that does its work. The [toolkit](../ui/README.md)
does that.

It can also have its window read aloud and magnified, with two
properties of it. The toolkit does this too:

- `_OMG_ACCESS`, as JSON: what the user is at. `_OMG_WHOLE`: all that
  there is, after the reader has asked with a message of that name.
  [`tools/ui/access.omg`](../ui/access.omg) says what is in them. They
  are only wanted while the number in `_OMG_READER` of the root window is
  not 0, and have to be written again when it is another one.
- `_OMG_FOCUS`, four numbers: the rectangle in the window where the user
  is. The magnifier follows it.

## The shell

The bar, the launcher, the background and messages are one more program,
`omg-shell`:

```sh
bin/omg --build tools/desktop/server/server.omg omg-desktop
bin/omg --build tools/desktop/shell/shell.omg omg-shell
bin/omg --build tools/desktop/notify-send.omg notify-send
OMG_FONTS=$PWD/tools/draw/fonts ./omg-desktop --window --session ./omg-shell
```

With `--session` the desktop is there for the shell: when the user logs
out, both end.

- **The bar** has a button for the launcher, the pinned programs, one
  button for each window, and the time. A click on a window's button
  brings it to the front, or minimises it when it is there already; the
  right button opens a menu. What does not fit is in a list at the end.
  A click on the time opens a calendar.
- **The alphabet** that is on is in the bar for keyboards with two.
- **The volume** is in the bar while a [sound server](sound/README.md)
  runs. A click shows a slider for everything and one for each program
  that plays; the wheel over it changes the first by 5 %. With several
  sound cards it also says on which to play. It is not there on a
  computer without a sound card.
- **The brightness** of the screen is in the bar, with a sun, where the
  [power service](../power/README.md#the-light-of-the-screen) can change it.
  A click shows a slider, and the wheel over it changes it by 5 %. The keys
  of the notebook for it work without the desktop, and the number is shown
  for a moment. The light goes off when a minute has gone since the screen
  was locked, or since it would have been, where nobody has a password.
- **Wireless networks** are in the bar while a [service](../wifi/README.md)
  has an adapter for them. The icon shows how strong the network is that
  the computer is in. A click lists what is there; one with a password
  asks for it below the list, and a click on one that was used before
  joins it. A message says when a password that was right is not any more.
- **The battery** is in the bar of a computer that has one, with how full
  it is. A click says how long that lasts. On OMG OS the [power service](../power/README.md)
  reports the charge and the cable as they change. The files in
  `/sys/class/power_supply` give the rate and work on their own on Linux.
- **The background** has a menu too, for the programs and the settings.
- **The launcher** lists the installed programs. Type a part of a name,
  or of what the program is for, and press Enter. The right button pins
  a program to the bar. The button below is for leaving: log out, and on
  a machine that [`tools/init`](../init/README.md) has started also
  restart and switch off, and restart into Windows or another system that
  [the firmware](../os/firmware/README.md) of the computer knows. For these
  the windows are asked to close first, and after five seconds the user
  is asked about those that are still there. While the power service runs,
  "Sleep" beside "Switch off" keeps the windows open. A screen with a
  password locks before sleep, even when it was the lid that asked.
- **Messages** come up in the corner above the bar for six seconds, and
  stay while the mouse is on them. They wait while a window fills the
  whole screen. A program that ends with an error leaves one too.
- **A camera or a phone** that is plugged in is offered to be looked into, for half a
  minute. The [file manager](../apps/files/README.md#folders-of-other-computers) shows its files.
- **When something is wrong** a message stays until it is answered or no
  longer true, and most of them do not wait for a window that fills the
  screen:
  - A program that does not answer can be ended, or be waited for. Then
    nobody asks again until its window is closed once more. It is told
    to end first; three seconds later it is ended without being asked.
    The menu of its button in the bar has "End program" as well. When its
    process belongs to another user, or is not known because the program
    runs on another computer (`ssh -X`; the window names another process,
    `_NET_WM_PID`, than the one that holds the connection), only its
    windows are closed.
  - When [a report of a crash](../crash/README.md) is ready, "Open report"
    shows it in Logs. To open it without a mouse, press Logo + M, Tab
    and then Enter. "Not now" puts it away. The shell only
    announces new reports of this user's programs that the user can read.
    It leaves the command line and the rest of the report out of the message.
  - A disk that is nearly full, that of the user's files or that of the
    system: once when less than a tenth of it is free and less than 2 GB,
    and once more when less than a fiftieth is and less than 200 MB, or
    when it takes hardly any more files. "Make room" opens
    [Disk space](../apps/space/README.md).
  - A disk on which the kernel has found damage, or that takes nothing any
    more (`/proc/fs/omgfs`). "Check" opens a terminal with
    [`admin fsck`](../os/check/README.md). Who may not change the system is
    told to ask somebody who may.
  - A battery that is used and holds 10 percent, and again at 5 percent,
    with "Switch off".
  - Memory that is nearly used up: less than a sixteenth of it is free, and
    less than 400 MB, for three seconds. The message names the program that has
    the most, and "Show programs" opens the
    [system monitor](../apps/monitor/README.md).
  - No memory at all: then the kernel ends the program that has the most. The
    message says which one that was, and starts it again if it was started here.
    The window server, the login service, the sound and this shell go last
    ([`shortage.omg`](../lib/shortage.omg)).

| Keys | |
| ---- | - |
| The key with the logo | The launcher |
| Logo + 1 to 9 | That button of the bar; they are the keys, whatever they write |
| Quieter, louder, mute (the keys with loudspeakers) | The volume for everything |
| Darker, brighter (the keys with a sun) | How bright the screen is |
| Play, pause, stop, next, previous (the keys for music, and the buttons on headphones) | They are for the [music player](../apps/music/README.md), whatever is in front, or for the first program whose `.desktop` file has `X-OMG-MusicKeys=true`: it is run with `--toggle`, `--pause`, `--next` or `--previous` |
| Print | A picture of the screen, in the folder `Pictures`; a message says so, and a click on it opens the picture. With the key with the logo as well it is the same |
| Alt + Print | One of the window in front, with its frame and what lies over it |
| Logo + D | All windows out of the way, and back |
| Logo + B | To the bar, and with Escape back again |
| Logo + M | To the last message, or to its buttons, and with the next press to the one before it. One that has gone from the screen comes back. Delete puts it away |
| Logo + L | Lock the screen, for who has a password |
| Alt+Tab, Alt+F4, Alt+F10 | As [above](#the-window-server): these are the server's |
| Tab, arrows, Enter, Escape | Everything in the bar, the launcher and the menus |

### Who listens and looks

- While any program records, there is a red microphone in the bar, with the names of
  the programs. A click shows them, each with a button that ends it, and how loud the
  microphone is. The names come from the [sound server](sound/README.md#microphones),
  through which every recording goes: a program can choose its name, but not
  whether it is there.
- While a webcam is in use, there is a red camera. The kernel says so in
  `/sys/bus/usb/devices/…/driver`: a program has the camera's interface. It is looked
  at once a second, and which program it is the bar does not know.
- On other systems than OMG OS the camera is not shown, because there a driver has it
  all the time.

### Settings

There is [a window](../apps/settings/README.md) for them. They are in
`~/.config/omg/desktop.toml`, and a change there is seen within a second,
by the window server too. All keys and what they are when they are left
out:

```toml
wallpaper = "#3B6EA5"            # a colour, or a picture (PNG, JPEG, GIF, WebP)
theme     = "light"              # or "dark"
contrast  = false                # true: black, white and few strong colours
scale     = 1.0                  # 1.0 to 3.0; for the shell and new windows. Left out, it
                                 # follows from the size of the screen (see below)
magnifier = 1.0                  # the screen, up to 8 times as large
reader    = false                # read the screen aloud
pace      = 1.0                  # how fast, 0.5 to 4.0
pitch     = 110                  # of its voice, 60 to 250 vibrations a second
braille   = true                 # write on a Braille display when one is plugged in,
contracted = false               # with the short forms of English and German
braille_view = false             # and a picture of it at the top of the screen
sticky    = false                # Shift, Ctrl and Alt one after the other with keys
pad       = false                # the number pad moves the pointer
touch_tap = true                 # a short touch of the touchpad is a click
touch_natural = true             # what is on the screen goes where two fingers go
touch_speed = 5                  # how fast it moves the pointer, 1 to 10
touch_typing = true              # what touches it while somebody types does not count
steady    = 0                    # ms after which the same key counts again, to 1000
pinned    = []                   # in the bar, by the names of their files: ["browser"]
clock     = "24"                 # or "12"
language  = ""                   # what the system says (LANG); or a code: "de"
zone      = ""                   # what the computer says; or a place: "Europe/Berlin"
layout    = ""                   # as the server was started; or one of the keyboards above
lock      = 10                   # lock the screen after so many minutes without a key or
                                 # the mouse; 0 is never

[keys]                           # none; what the logo key does with others
t = "terminal"                   # start this program
```

A key that is wrong is passed over, and a message says why.

The four about the touchpad are for [`omg-touchpad`](../touchpad/README.md). The window
server tells it those that the user has set; one that is left out is as
`/etc/touchpad.toml` has it for this computer.

Without `scale` the desktop takes what suits the screen. Screens say how
many millimetres they are wide; one with about 100 dots to an inch gets
1.0, and one of 27 inches with 3840 x 2160 dots gets 1.5. On OMG OS the
screen's own words are in `/sys/class/graphics/fb0/edid`, if the computer
started from UEFI. When nobody knows the size, it is 1.0, or 1.75 on a
screen with 2000 rows or more.

With another [language](../lang/README.md) the bar, the launcher, messages and
the frames of windows change at once. Programs that are started from then
on find it in `OMG_LANGUAGE` and `LANGUAGE`. In Arabic and Hebrew the
bar begins on the right, and the buttons of a window are on its left.

### Programs

A program is installed when there is a file for it, `NAME.desktop`, in
the format that Linux desktops share, in `~/.local/share/applications`,
`/opt/share/applications` or `/usr/share/applications`:

```ini
[Desktop Entry]
Type=Application
Name=Web browser
Name[de]=Webbrowser
Comment=Look at pages on the internet
Exec=/bin/browser %u
Icon=browser
Keywords=internet;www;
```

Its picture is a PNG file, `icons/hicolor/48x48/apps/browser.png`,
beside the directory `applications`. The bar and the launcher draw it 24
and 32 points wide, so 48, 64 and 128 pixels are the sizes to have.
Without one the program gets a tile with its first letter. The pictures
of OMG OS's own programs are drawn by
[`make_icons.omg`](icons/make_icons.omg), which is the place to change
them or to add one; a test compares. [`apps.omg`](shell/apps.omg)
says which keys count. Names in other languages stand in the file, as
`Name[de]`, or in those of [`tools/lang`](../lang/README.md). A program finds the theme and the scale of the
user in `OMG_THEME` and `OMG_SCALE`, and in `_OMG_LOOK` of the root
window, which changes with the settings; the [toolkit](../ui/README.md)
takes care of that.

Those of OMG OS itself are in [`usr/`](usr/), together with the service
that starts the desktop. That directory is `/usr` of the system
([ADR 5](../../docs/adr/0005-layout-and-start.md)).

### Messages from programs

```sh
notify-send "Backup" "All 214 files are safe."
notify-send --wait --stay "Water the plants"     # once somebody is there, and until it is closed
```

```omg
import "tools/desktop/notify.omg" as notify
notify.send({title: "Backup", text: "All 214 files are safe.", app: "backup"})
```

[`notify.omg`](notify.omg) lists what a message can have. Only programs
of the same user can send them. `notify-send` also finds the desktop when `DISPLAY` is not
set, as in a [crontab](../cron/README.md).

### How it works

One process, one connection to the window server, one loop around
`tcp_poll`. What is in the windows is made of the toolkit's buttons,
lists and menus.

| File | |
| ---- | - |
| `shell/shell.omg` | The loop, keys, leaving |
| `shell/host.omg` | Shows windows of the toolkit as bars and menus, without a frame |
| `shell/desk.omg` | The windows of all programs, and starting programs |
| `shell/apps.omg` | Which programs are installed |
| `shell/pictures.omg` | Their pictures |
| `shell/silent.omg`, `crashes.omg`, `disk.omg`, `damage.omg`, `battery.omg`, `memory.omg` | What to do about programs that do not answer or crash, a full or a damaged disk, an empty battery, no memory |
| `shell/sticks.omg`, `phones.omg` | What to offer when an encrypted stick, a camera or a phone is plugged in |
| `shell/capture.omg` | Pictures of the screen, with the key Print |
| `shell/bar.omg`, `volume.omg`, `light.omg`, `watched.omg`, `wireless.omg`, `calendar.omg`, `launcher.omg`, `background.omg`, `messages.omg` | What there is to see |

- The shell can crash without harm: the server starts it again, and it
  finds the windows in the server's lists.
- It starts the programs that have a file in `~/.config/autostart` or
  `/etc/xdg/autostart`, as other desktops do, but not again after a
  crash of its own: whoever starts it, the server or the
  [login service](../login/README.md), says `OMG_SESSION=first` or
  `again` to it.
- With `--outline FILE` it writes down what a screen reader would say
  about its windows, whenever that changes. The tests wait for that
  instead of comparing pictures. With `OMG_TROUBLE=FOLDER` it looks there
  for how full the disk, the battery and memory are, for damaged disks,
  crash reports, the networks and for what is on USB
  (`tests/desktop-shell/do.sh` writes the files).
- On Linux, at 1024 x 768 with nothing to do, it used less than a
  hundredth of a second of processor time in ten seconds, the server
  0.03 seconds, and each had about 9 MB of memory (December 2026, a
  shared cloud machine).
- On OMG OS it was tried by hand, in QEMU: started by init when the
  machine starts, with the mouse and the keyboard, a game started from
  the launcher, and each of the three ways to leave.

Tests: `tests/run.sh desktop-shell`.

## Limits

- Linux and OMG OS only. `--screen` was tried on OMG OS in QEMU and with
  made-up devices on Linux, never on the console of a real Linux machine
  or on real hardware. It needs 32 bits for each pixel.
- With `--screen`, a mouse or keyboard that is plugged in later is not
  noticed, and touchpads and touch screens that say where the finger is,
  not how it moved, do nothing.
- Other people's X11 programs do not run on it: there are no windows
  inside windows, no drawing by the server and no fonts. The only extension
  is MIT-SHM, for pictures in memory that both see
  ([ADR 47](../../docs/adr/0047-pictures-in-shared-memory.md)).
- Only programs with windows of the [toolkit](../ui/README.md) say that
  they answer. One that opens its window with `window_open` is noticed
  when it was told to close and then sends nothing at all for five
  seconds, but not while somebody types into it.
- The bar and the lock before sleep have tests with made-up files and a
  stand-in for the power service on Linux. On one real laptop the bar showed
  its battery; the lock before sleep was not tried there.
- As on X11, every program that is let in can see the titles of all
  windows, read the clipboard, and ask for a window to be closed.
- One screen, at one size that is set at the start, 96 dots to an inch.
- Which program a window belongs to is known from its title, or because
  the program was just started: the runtime does not tell the server a
  name yet (L26 in the backlog). A guess can be wrong.
- The keyboards were compared with those of X11 by program; nobody has
  typed on real ones, and nobody who writes these languages every day has
  tried them or the input methods.

## Speed of the window server

`window_draw` in a loop from one built program, December 2026, on 4
processors of a shared cloud machine, no KVM, compared with Xvfb, the X
server written in C that is used for tests. Lowest and highest of five
and of two runs:

| Window | OMG | Xvfb |
| ------ | --- | ---- |
| 320 x 200 | 4,557 to 5,270 pictures a second | 5,030 to 5,149 |
| 800 x 600 | 438 to 569 | 619 to 633 |
| 1000 x 700 | 322 to 389 | 452 to 455 |

A window that covers all of the screen is not put into the picture of the screen
first, and large pictures lie in memory that the server shares with programs:
[what that is worth](../../docs/engineering/2026-12-29-pictures-to-the-screen.md).

With nothing to do it uses no processor time that could be measured in
five seconds, and 5 MB of memory at 1024 x 768.

Tests: `tests/run.sh desktop` and `tests/run.sh reader`.
