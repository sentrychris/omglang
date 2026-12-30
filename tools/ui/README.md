# The toolkit

Buttons, text fields, lists, tables, menus and dialogs for programs that
open a window. It is written in OMG, draws with
[`tools/draw`](../draw/README.md), and needs nothing else: no C, no
system library. A window looks the same on every system, in a light and
a dark theme, both also with high contrast, and at any scale. All of it
can be used from the keyboard, and on OMG's desktop a
[screen reader](../desktop/reader/README.md) reads it aloud.

To see everything it has:

```sh
bin/omg --build tools/ui/gallery/gallery.omg gallery && ./gallery
OMG_SCALE=2 OMG_THEME=dark ./gallery
OMG_THEME=strong-light ./gallery         # or strong-dark
```

## A first window

```omg
;;;omg
import "tools/ui/ui.omg" as ui

ui.use_wishes()
alloc win := ui.Window("Greeter", 320, 120)
alloc name := ui.Field("Name", "", none)
proc greet() {
    ui.message(win, "Hello", f"Hello, {name.text()}!", "info")
}
win.show(ui.set(ui.Column([
    ui.labelled(name),
    ui.set(ui.Button("Greet", greet), {primary: true})
]), {pad: 16, gap: 12}))
win.run()
```

`ui.omg` is the one file to import. A window holds one widget, which
holds others. `ui.set(widget, {...})` changes any of the fields below
and returns the widget, so that it can be made and set in one go.
`win.run()` returns when the window is closed or `win.quit()` is called.
`ui.run([one, two])` runs several windows until the last one is closed;
one that is appended to that list later joins them.

What the user does calls the proc that the widget was given, its `fn`,
which may be none. What the program changes itself with `set_at()`,
`set_on()` or `set_text()` does not call it. `choose()` does: it is the
same as when the user chooses.

## What there is

| To hold others | |
| --- | --- |
| `Column(kids)`, `Row(kids)` | below or next to one another |
| `Flow(kids)` | next to one another, and on below where the room ends, as words do |
| `Grid([[a, b], [c, d]])` | rows and columns that line up; `columns: [0, 1]` says which take the room that is left |
| `Box(kid)` | room around one widget, with a background if `fill` names a colour |
| `Space()` | nothing: it takes what room is left and pushes the rest to the far side |
| `Scroll(kid)` | a part of a window that scrolls |
| `Tabs([["General", widget], ...])` | pages, one at a time; `turn_to(at)`, `on_change` |
| `Split(a, b)` | two widgets with a border that can be moved; `upright` puts one over the other. While one is not shown, the other has all the room |
| `Section(title, kid)` | a title over what belongs to it |
| `form([widgets])`, `labelled(widget)` | widgets with their names beside them, or above |

| To read | |
| --- | --- |
| `Label(text)`, `paragraph(text)` | one line, or as many as it takes; `kind` is `"body"`, `"strong"`, `"small"`, `"title"`, `"heading"` or `"code"`; `set_text(s)`. With `as_is` it shows a name, which is not to be translated |
| `Line()` | between things |
| `Picture(image, name)` | what `tools/draw/image.omg` reads |
| `Progress(name, at)` | `at` is 0 to 1, or -1 when nobody knows; `set_at(n)` |

| To use | `fn` is given |
| --- | --- |
| `Button(text, fn)` | nothing. `primary` (Enter pushes it), `danger`, `flat`, `icon`, `icon_size`, `upright` (the icon stands above the text) |
| `Check(text, on, fn)`, `Switch(text, on, fn)` | whether it is on |
| `Toggle(text, on, fn)` | the same, as a button of a tool bar that stays down while it is on |
| `Radio(name, options, at, fn)`, `Choice(name, options, at, fn)` | the number of the one chosen, from 0. `set_options(texts)` of a radio gives them other words. A `Choice` with `enter_opens: false` leaves Enter to the button in colour |
| `Slider(name, low, high, at, fn)` | the value. `step`, `shows` (value to text) |
| `Field(name, text, fn)` | the field; `text()`, `set_text(s)`. `hint`, `icon`, `limit`, `secret`, `readonly`, `set_bad(s)` (what is wrong with the text, "" for nothing), `on_enter` |
| `Number(name, low, high, at, fn)` | the number. `step`; `whole: true` leaves out what is behind the point |
| `Area(name, text, fn)` | the area, for many lines. `wrap`, `numbers`, `tabs`, `kind`; `inks` (colours for parts of a line), `marks` (colours behind them), `sign` (a line that something is wrong with), `way: "left"` for lines that all begin at the left, whatever they are written in, `framed: false` where it fills a window |
| `List(name, items, fn)` | the list; `at` is the row chosen, `many` allows several (`picks()`), `on_open` is for two clicks or Enter, `on_remove` for the key Delete |
| `Table(name, columns, rows, fn)` | the same, with heads that sort: numbers as they are, texts as a dictionary does; see `column()`. `main` is the column that says what a row is (0), the others are grey; `set_columns(columns)` for others, and rows that fit them right after |
| `MenuBar([["File", items], ...])` | nothing |

Items of a menu are `item(text, key, fn)`, `tick(text, on, fn)`,
`more(text, items)` and `line()`. The keys written in a bar, such as
`"Ctrl+S"`, work whether its menu is open or not. Where a menu depends
on what is going on, give a proc that returns the items. A menu whose title is
one word for two things in English is `[say.meant("the looks of a text", "Format"), items, true]`:
`true` says that the title is translated already. Every widget
can have a `menu` for the right mouse button: items as well, or a proc.

Dialogs return at once, and what comes after the answer goes into the
proc: `message(win, title, text, kind)`,
`confirm(win, title, text, yes, danger, fn)`,
`prompt(win, title, name, start, yes, fn)`, and
`dialog(win, title, widget, buttons, on_cancel)` for anything else.

Colours: `choose_color(win, [x, y, w, h], now, none_text, fn)` opens a
table of them beside that place, with a way to any other one. They are
numbers like `0xD9302C`, and -1 is none, which can be chosen when
`none_text` says what that means ("Automatic"). Each has a name for those
who do not see it: `colors.name_of(c)`.

Files: `open_file(win, options, fn)`, `save_file(win, options, fn)` and
`choose_folder(win, options, fn)` give `fn` a path. The options are a
dict, `{}` at least: `title`, `folder`, `name`, and
`kinds: [["Text", [".txt", ".md"]], ["All files", []]]`. What is there
already is only replaced after a question. With `many: true` several files can
be opened, and `fn` gets a list of paths. `check` is a proc that is given what
`fn` would get, and returns `""` or why it will not do: that is said, and the
dialog stays. `on_cancel` is called when there is no answer. The table in them is
`files.Folder` in [`files.omg`](files.omg), for programs that show
folders themselves.

An `icon` is the name of one of those in [`icons.omg`](icons.omg), which
take the colour of the text, or a picture: `ui.icon_of(image)`, with
what `tools/draw/image.omg` reads from a PNG, JPEG, GIF or WebP file.

Every widget has `grow` (its share of the room that is left), `width`,
`height`, `align`, `tip` (a hint that pops up), `show(yes)` and
`enable(yes)`. Sizes are for a scale of 1; `ui.px(n)` makes them pixels.
The comment at the top of each file says more, and so does the one above
each class.

## The window

- `win.hear(handle, fn)` calls it as soon as another program or a connection
  has said something that can be read there, and until then the window
  sleeps; `win.deaf(handle)` ends that.
- `win.feed(handle, is_full, fn)` is for what is written there and can be more
  than a pipe holds: while `is_full()` says that some is left, `fn` is called
  whenever there is room. A program that only writes on when it has heard
  something can wait for ever, because the other side waits for the rest.
- `win.after(ms, fn)` and `win.every(ms, fn)` call a proc later;
  `win.cancel(id)` takes it back. A program does its work there or
  between its own calls of `win.turn()`, which is what `run()` repeats.
- `win.shortcut("Ctrl+F", fn)` for keys that are in no menu.
- `win.restyle(scale, theme)` changes the scale and the theme of the
  whole program at once. `ui.use_wishes()` takes them from `OMG_SCALE` and
  `OMG_THEME` before the window is made, and on OMG's desktop from the
  settings while the program runs. Elsewhere the scale is that of the screen
  (`window_scale()`), also when it changes, until the program or
  `OMG_SCALE` says another. `OMG_SCREEN_SCALE` stands for the screen in tests.
- `win.copy(text)` and `win.paste()` are the clipboard.
- `win.mouse_held` says which of `core.SHIFT` and its like were down when a button of the mouse was pressed or let go or
  the mouse moved, and `win.wheel_held` when its wheel was turned.
- `win.set_focus(widget)` gives the keyboard to a widget.
- `win.to_front()` brings the window before those of other programs, for
  when the user has asked for it somewhere else. Only on an X server.
- `win.set_full(true)` fills the screen with the window, and `win.is_full()`
  says whether it does: the desktop has ways of its own to change that, so ask
  in `win.on_resize`. It gives false where it cannot be done (only an X server
  can). A widget whose `pointer(x, y)` is `"none"` hides the pointer there.
- `win.host.awake()`, called now and then, tells the desktop that somebody watches
  although they touch nothing.
- `win.show_pixels(b, w, h, x, y)` is for films: a widget that has its pixels
  ready (blue, green, red and one more byte for each) shows them at once, without
  the picture that the window keeps of itself. When something lies over them, a menu
  or a message, the widget is painted instead, so its `paint()` has to draw the
  same. [`screen.omg`](../apps/gameboy/screen.omg) is an example.
  For pictures of 256 KB and more there is a way without any copy: `win.loan(n, others)`
  gives memory for `n` bytes, `{px, number}`, which the program fills itself, and
  `win.show_loan(m, w, h, rows, x, y)` shows the first `rows` rows of it. Ask for another
  loan for the next picture. It is `none` where that cannot be, as on Windows, and then
  `show_pixels` is the way. [`stage.omg`](../apps/films/stage.omg) is an example, also of
  other processes that help to fill it (`others`).
- `win.may_close := proc() { ... }` is asked when the user closes the
  window. It can say false, ask them something in a dialog, and close it
  later with `win.shut_by_user()`. `win.on_close` is called when it is
  gone, also when nobody was asked: the desktop has crashed, or the
  connection to it broke. What is not saved has to be kept there.
- `win.help := "programs/files"` is the page that F1 opens in
  [the help](../apps/help/README.md). `win.run()` sets it to the one with
  the name of the program, so most programs need not. A window that is
  shown with `win.start()` alone has none: login screens do that, and must
  start nothing. `win.on_help := proc(page) { ... }` shows it another way.

On an X server (every Linux desktop, and that of OMG OS) a window speaks
to the server itself, in [`xwindow.omg`](xwindow.omg); elsewhere, and with
`OMG_WINDOW=runtime`, it is a window of the runtime, that of
`window_open()`. Those of the runtime cannot be asked before they close,
nothing can be dragged from them to other programs, and they do not know
dead keys: `´` and `e` make é in the others, on any desktop.

The others also answer when a desktop asks whether the program is still
there (`_NET_WM_PING`). They do so in `win.turn()`: whoever works for more
than a few seconds without it is taken for a program that hangs, and the
user is offered to end it.

## The keyboard

| Keys | |
| --- | --- |
| Tab, Shift+Tab | to the next widget, or the one before |
| Space, Enter | push the button; Enter elsewhere pushes the `primary` one |
| arrows, Home, End, Page Up, Page Down | choose in a list, a table, tabs, a slider, a menu |
| letters | in a list or a menu, to the next row that starts with them, one letter or several |
| F10, or Alt with the first letter of a menu | to the menu bar |
| Shift+F10, or the key with the menu | the menu of the right mouse button |
| Ctrl+Page Up, Ctrl+Page Down | turn the pages of `Tabs` |
| Escape | closes the menu or the dialog |
| F1 | the page about this program in the help |
| Ctrl+C, X, V, A, Z, Y | in text, as everywhere |
| Ctrl+. | in text: [emoji and other signs](../typing/README.md#using-them) by what they are called |

## A widget of your own

Extend `ui.Widget`. This one shows a level from 0 to 1:

```omg
class Level extends ui.Widget {
    alloc role := "meter"
    proc init(name, at) {
        super.init()
        self.name := name
        self.at := at
    }
    proc wide() { return [ui.px(40), ui.px(120)] }     # the least, and what it likes best
    proc tall(w) { return [ui.px(8), ui.px(8)] }
    proc value() { return f"{floor(self.at * 100)}%" }
    proc paint() {
        canvas.fill(self.x, self.y, self.w, self.h, ui.color.line)
        canvas.fill(self.x, self.y, floor(self.w * self.at), self.h, ui.color.accent)
    }
    proc set_at(at) {
        self.at := at
        self.damage()                                  # draw it again; changed() if its size differs too
    }
}
```

`paint()` draws only inside the widget's own rectangle, and everything
that it depends on has to end in `damage()`: a window draws again only
what was damaged. [`core.omg`](core.omg) lists the other procs, for the
mouse and the keys. Compare widgets by `id`, never with `==`, which
would compare all that is in them. A class can hold the names `x`, `y`,
`w` and `h` only for its place, which `put()` sets.

A widget that draws shades and lines of its own takes its colours from
`ui.color` and draws lines around what is selected when `theme.now.strong`
is true, because a shade alone says little there. `shade()` in `core.omg`
does both.

`wheel(turn, x, y)` is asked when the wheel turns over a widget, and
`slide(turn, x, y)` when two fingers on a touchpad go to the side: 1 is a step
to the right, in the direction of reading. Who answers `false` leaves it to
the widget around it. A `Rolling` does both. A wheel with Shift is a `slide` where
something can go to the side, which a widget says with `sideways()`.

A game wants to know how long a key stays down. A widget with `holds: true` is
asked with `key_down(name, held, code)` first, once for each key, and what it
says true to is no letter and no shortcut any more. `key_up(name, code)` follows
when it comes up, or when the keyboard goes to another widget or window. On Windows
only named keys, letters, digits and `, . + -` can be held, since the system's events
do not say when others come up, and none of them is told when the window loses the
keyboard.

### For who does not see it

`role`, `name`, `value()` and `states()` are what a screen reader says,
with the roles of [ARIA](https://www.w3.org/TR/wai-aria/).
`win.outline()` gives them as text for the whole window, which is what
the tests read; for tests of whole machines
[`outline.omg`](outline.omg) writes it to a file whenever it changes.
Everything that can be used needs a `name`, also a button
that shows nothing but an icon. For more there is:

| | |
| --- | --- |
| `parts()` | the rows, items or pages in a widget, each with its `role`, `name`, `states` and `rect` |
| `here()` | which of them the arrow keys have come to; found through the states unless the class says otherwise |
| `reading()` | for a text: the line with the caret, where in it that is, and what is selected |
| `spot()` | the rectangle that the magnifier follows |
| `leads` | a list that the arrow keys go through while this widget has the keyboard, as below a field to search in; what is chosen there is said |
| `quiet` | true for what changes by itself, like a clock: said only when somebody asks |
| `role: "status"`, `role: "alert"` | a label that tells the user something: it is said when it changes, at the next pause or at once |
| `news` | what of that is said by itself, if not all: `"Saved"`, but not the number of the line, which changes with every key. Of a list: what is said after its name and its row |
| `role: "region"` | one of several pages that take turns in a window, as in the installer: its `name` and the texts on it are said when it is shown, like those of a dialog |

[`access.omg`](access.omg) makes of these what the reader is told, and
says how a program without the toolkit can tell the same.

### From right to left

In a language that is written from right to left
([`tools/lang`](../lang/README.md)) the whole window is laid out in the
mirror: the first of a row is on the right, a menu opens to the left, the
arrow keys go where they point. A widget need not know. For it `x` grows
in the direction of reading, and the window turns events and rectangles
round where the screen is, and `canvas.omg` does so with what is painted.
Letters and pictures are not turned, but icons that point somewhere are
exchanged for the ones that point the other way.

What does not follow the direction of reading says so:

| | |
| --- | --- |
| `plain_keys` | true for a widget that wants the arrow keys as they are on the keyboard: a text, a terminal |
| `from_left` | true for a `Grid` that is the same everywhere, like the keys of a calculator, and for a `Scroll` with code in it |
| `canvas.mirror(false)` | in `paint()`, for a drawing that has a left and a right of its own; it returns what to set again afterwards |
| `win.mirrored` | whether this window is in the mirror |

Words take more room in other languages. A label that has to stay in one
piece says so with `whole: true`, or it is cut off with … where there is too
little room. The columns of a table are at least as wide as their titles, and
`table.fit(k)` makes a column as wide as the longest text in it.

## Testing a program

No screen is needed. Give the window the events that `window_poll()`
would return, and look at what it says. With the first program above:

```omg
proc key(what) {
    win.handle(["key", what, 0])               # 1 for Shift, 2 for Ctrl, 4 for Alt
}
win.handle(["down", 40, 50, 1])                # the left button at 40, 50
win.handle(["up", 40, 50, 1])
for k in ["A", "d", "a", "enter"] { key(k) }
win.tick()
emit win.outline()
canvas.target(win.pic)
canvas.save_png("window.png")
```

Set `win.clock` to a proc that returns milliseconds, so that a test
decides what time it is, and `OMG_FONTS=tools/draw/fonts`, so that the
pixels are the same everywhere.

## Dragging

Text that is selected can be dragged in every field, and to other fields.
For other things, a widget lets things be dragged away from it with `loads`, and takes
what is dropped on it with `takes`:

```omg
from.loads := proc(list, row) {
    return {kind: "fruit", data: list.picks(), text: "2 apples", icon: "file"}
}
to.takes := {
    offer: proc(list, load, row, held) { return load.kind == "fruit" ? "Put into the basket" : "" },
    take: proc(list, load, row, held) { eat(load.data) },
    wait: none
}
```

The answer of `offer` is what the user reads beside the pointer, and an
empty one says that this is not the place. Rows that are chosen are
dragged together, a list scrolls when something is held near its edge,
`wait` is called when it is held at one place for a second (a folder can
open then), and Escape stops it. When the widget under the pointer has no
use for a load, the one around it is asked.

Things go from one program to another in the same way, ours or not (the
protocol, XDND, is the one that others use too). A load goes out if it
has `paths`, a list of files, or `words`, a text. One that comes in has
the kind `"paths"` or `"words"`, with the same in `data`:

```omg
from.loads := proc(list, row) {
    return {kind: "paths", data: list.picks(), paths: list.picks(), text: "2 files", icon: "file"}
}
to.takes := {
    offer: proc(list, load, row, held) {
        if load.kind != "paths" { return "" }
        return (held & 2) != 0 ? ["Copy here", "copy"] : ["Move here", "move"]
    },
    take: proc(list, load, row, held) { fetch(load.data, (held & 2) != 0) },
    wait: none
}
```

`offer` can say whether it copies or moves, as here with Ctrl. Whoever
takes files moves them itself; the program that they came from only looks
again. [`drag.omg`](drag.omg) says the rest.

## Files

| File | What is in it |
| ---- | ------------- |
| [`ui.omg`](ui.omg) | the names above |
| [`theme.omg`](theme.omg) | colours, sizes, fonts |
| [`core.omg`](core.omg) | what every widget has, and layout |
| [`window.omg`](window.omg) | drawing, events, focus, timers, layers. A window whose dialogs lie over a picture that something else draws, and hang from a bar (`ledge`), is [the browser's](../browser/panel.omg) |
| [`controls.omg`](controls.omg), [`icons.omg`](icons.omg) | labels, buttons, sliders, tabs; icons drawn from lines |
| [`edit.omg`](edit.omg), [`text.omg`](text.omg) | text and its undo; the widgets that show it |
| [`scroll.omg`](scroll.omg), [`lists.omg`](lists.omg) | scrolling; lists and tables |
| [`access.omg`](access.omg) | what a screen reader is told |
| [`drag.omg`](drag.omg), [`xdnd.omg`](xdnd.omg) | what is dragged from one widget to another, and from one program to another |
| [`menus.omg`](menus.omg), [`dialogs.omg`](dialogs.omg) | menus, choices, dialogs |
| [`files.omg`](files.omg) | a table that shows a folder; asking for a file |
| [`colors.omg`](colors.omg) | asking for a colour |
| [`screen.omg`](screen.omg), [`xwindow.omg`](xwindow.omg) | where a window is shown: in one of the runtime, or on an X server |
| [`gallery/`](gallery/gallery.omg) | everything in one window |

## Limits

- Menus and dialogs are drawn inside their window and cannot be larger
  than it is.
- There is no tree.
- Times of files are told by how long ago they were, and by the date in
  UTC after a day, because OMG does not know the time zone.
- Chinese, Japanese, Korean, Vietnamese and Amharic are written with
  [input methods](../typing/README.md) of our own; those of other desktops
  are not used.
- On Windows, and with `OMG_WINDOW=runtime`, the user cannot be asked
  "Save first?" when they close the window, and things are dragged only
  inside one window.
- Files and texts are all that goes from one program to another by
  dragging, and only files that are on this computer.

Tests: `tests/run.sh ui` ([`tests/ui/`](../../tests/ui/README.md)).
