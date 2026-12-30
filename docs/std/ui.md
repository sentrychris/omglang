<!-- Made from std/ui.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/ui

Programs with windows: buttons, texts, lists, tables, menus and dialogs.

```omg
import "std/ui" as ui

alloc win := ui.Window("Greeter")
alloc name := ui.Field("Your name")
alloc greet := ui.Button("Greet", proc() {
    ui.message(win, "Hello", f"Hello, {name.text()}!")
})
win.show(ui.set(ui.Column([ui.labelled(name), greet]), {pad: 16, gap: 12}))
win.run()
```

A window looks the same on Linux, macOS and Windows, and needs nothing else there. It can
be used from the keyboard alone.

A window shows one widget, and that holds others: a `Column` or a `Row` of buttons,
fields and texts. `ui.set(widget, {...})` changes how a widget is and gives it back.
Every widget has these:

- `width`, `height`: how large it is, if not as large as it needs
- `grow`: its share of the room that is left over, 0 for none
- `align`: where it stands in its room: "start", "center", "end" or "fill"
- `tip`: a hint that is shown when the mouse rests on it
- `show(yes)`, `enable(yes)`: whether it is there, and whether it can be used

Sizes are the same to the eye on every screen; `ui.px(n)` makes pixels of them. On a
screen that is set to 150 % a window has more pixels, and is as sharp as others there.

When somebody uses a widget it calls the proc that it was made with, `fn` below. What
the program changes itself, with `set_text`, `set_at` or `set_on`, does not call it.

It works on X11 (every Linux desktop), on Windows and on macOS, in
programs that are run or built, but not as JavaScript or through C.

| | |
| --- | --- |
| [`Window`](#window) | A window: its title, and how wide and high it is inside, `ui.Window("Notes", 480, 320)`. |
| [`run`](#run) | Show several windows, and come back when the last one is closed. |
| [`set`](#set) | Set any of a widget's fields, and give the widget back. |
| [`Column`](#column) | Widgets below one another. |
| [`Row`](#row) | Widgets next to one another, with `gap` and `pad` as in a `Column`. |
| [`Flow`](#flow) | Widgets next to one another that go on below where the room ends, as words do. |
| [`Grid`](#grid) | Rows of widgets that line up: `ui.Grid([[a, b], [c, d]])`. |
| [`Box`](#box) | One widget with room around it (`pad`), and a background if `fill` names a colour of `ui.color`. |
| [`Space`](#space) | Nothing. |
| [`Scroll`](#scroll) | A widget that may be larger than its room: the rest can be scrolled to. |
| [`Tabs`](#tabs) | Pages of which one is shown: `ui.Tabs([["General", widget], ["Sound", other]])`. |
| [`TabRow`](#tabrow) | The names of pages alone, for a program that shows the pages itself. |
| [`Split`](#split) | Two widgets with a border between them that can be moved. |
| [`Section`](#section) | A title over the widget that belongs to it. |
| [`form`](#form) | Widgets below one another, each with its name to the left. |
| [`labelled`](#labelled) | A widget with its name above it. |
| [`Label`](#label) | A line of text; `set_text(text)` changes it. |
| [`paragraph`](#paragraph) | A text that takes as many lines as it needs. |
| [`Line`](#line) | A thin line between things. |
| [`Picture`](#picture) | A picture, as `load_picture` gives it, and what it is called for somebody who cannot see it. |
| [`Progress`](#progress) | How far something has come: `at` is from 0 to 1, or -1 when nobody knows. |
| [`Button`](#button) | A button. |
| [`Toggle`](#toggle) | A button that stays down while something is on. |
| [`Check`](#check) | Something to tick. |
| [`Switch`](#switch) | The same as a `Check`, as a switch. |
| [`Radio`](#radio) | Several things of which one is chosen, all of them to be seen. |
| [`Choice`](#choice) | The same as a `Radio` in little room: the others are seen when it is opened. |
| [`Slider`](#slider) | A number from `low` to `high`, chosen by sliding. |
| [`Number`](#number) | A whole number from `low` to `high` that can be typed. |
| [`Field`](#field) | A line to type into: its name, what stands in it at first, and `fn`, which is given the field whenever it changes. |
| [`Area`](#area) | Many lines to type into, otherwise as a `Field`. |
| [`List`](#list) | A list of texts of which one can be chosen; with `many` several. |
| [`Table`](#table) | Rows of values below the names of columns, which are made with `column`. |
| [`column`](#column-1) | A column of a `Table`: its name, and how wide it is, 0 for what is left over. |
| [`MenuBar`](#menubar) | The menus at the top of a window: `ui.MenuBar([["File", items], ["Help", items]])`. |
| [`item`](#item) | Something in a menu: its text, a key that does the same, such as "Ctrl+S" or "" for none, and what it does. |
| [`tick`](#tick) | Something in a menu that is on or off. |
| [`more`](#more) | A menu in a menu. |
| [`line`](#line-1) | A line between the items of a menu. |
| [`message`](#message) | Tell something in a dialog. |
| [`confirm`](#confirm) | Ask whether to do something. |
| [`prompt`](#prompt) | Ask for a line of text. |
| [`dialog`](#dialog) | A dialog with any widget in it. |
| [`open_file`](#open_file) | Ask for a file that is there. |
| [`save_file`](#save_file) | Ask where to save a file. |
| [`choose_folder`](#choose_folder) | Ask for a folder. |
| [`choose_color`](#choose_color) | Ask for a colour, a number such as 0xd9302c. |
| [`load_picture`](#load_picture) | Read a picture from a PNG, JPEG, GIF or WebP file, for `Picture` and `icon_of`. |
| [`icon_of`](#icon_of) | A picture for wherever the name of an icon can stand. |
| [`Widget`](#widget) | What every widget is. |
| [`Drawing`](#drawing) | Room to draw in, `w` wide and `h` high: `draw` is given its place in the window, x, y, w and h, and paints there with `ui.canvas`. |
| [`canvas`](#canvas) | What draws: `fill(x, y, w, h, color)`, `frame(x, y, w, h, thick, color)`, `polygon(points, color)`, `gradient(...)` and more. |
| [`write`](#write) | Write a line of text while drawing, with its upper left corner at x and y, and give the x behind its end. |
| [`text_size`](#text_size) | How wide and how high a line of text is: `[w, h]`. |
| [`color`](#color) | The colours of the theme by their names: `window`, `text`, `muted`, `line`, `accent`. |
| [`px`](#px) | How many pixels `n` is on this screen. |
| [`apply`](#apply) | Make everything larger or smaller (1 is the usual size) and choose the colours: "light", "dark", "strong-light" or "strong-dark". |
| [`use_wishes`](#use_wishes) | The scale and the theme from the environment or the screen, once more. |
| [`save_picture`](#save_picture) | Save what a window shows as a picture. |

## Window

```omg
ui.Window(title: String, w: Int := 0, h: Int := 0)
```

A window: its title, and how wide and high it is inside, `ui.Window("Notes", 480, 320)`.
Without these two it is as large as what it shows needs.

- `show(widget)`: what is in it
- `run()`: open it, and come back when it is closed
- `quit()`: close it
- `tick()`: draw what has changed and call what is due, without waiting: before
  `save_picture`, and in tests
- `set_title(text)`
- `after(ms, fn)`, `every(ms, fn)`: call a proc later, once or again and again. They
  give a number with which `cancel(number)` stops it
- `shortcut("Ctrl+F", fn)`: a key that does something
- `copy(text)`, `paste()`: the clipboard
- `set_focus(widget)`: what is typed goes there
- `may_close`: a proc that is asked when somebody closes the window, and can say false
- `on_close`: a proc that is called when it is closed

## run

```omg
ui.run(windows: List)
```

Show several windows, and come back when the last one is closed. For a single one
there is `win.run()`.

## set

```omg
ui.set(widget, fields: Dict)
```

Set any of a widget's fields, and give the widget back.

```omg
alloc save := ui.set(ui.Button("Save", save_all), {primary: true, tip: "Ctrl+S"})
```

## Column

```omg
ui.Column(kids: List)
```

Widgets below one another. `gap` is the room between them, `pad` that around them.

## Row

```omg
ui.Row(kids: List)
```

Widgets next to one another, with `gap` and `pad` as in a `Column`.

## Flow

```omg
ui.Flow(kids)
```

Widgets next to one another that go on below where the room ends, as words do.

## Grid

```omg
ui.Grid(rows: [List])
```

Rows of widgets that line up: `ui.Grid([[a, b], [c, d]])`. With `columns: [0, 1]` the
second column takes what room is left.

## Box

```omg
ui.Box(kid)
```

One widget with room around it (`pad`), and a background if `fill` names a colour of
`ui.color`.

## Space

```omg
ui.Space()
```

Nothing. In a row or a column it takes what room is left, and so pushes what comes
after it to the far side.

## Scroll

```omg
ui.Scroll(kid)
```

A widget that may be larger than its room: the rest can be scrolled to.

## Tabs

```omg
ui.Tabs(pages: [List])
```

Pages of which one is shown: `ui.Tabs([["General", widget], ["Sound", other]])`.
`turn_to(n)` shows another, and `on_change` is a proc that is told of it.

## TabRow

```omg
ui.TabRow(names: [String], at: Int := 0, fn: Proc? := none)
```

The names of pages alone, for a program that shows the pages itself.

## Split

```omg
ui.Split(a, b)
```

Two widgets with a border between them that can be moved. With `upright` one is over
the other.

## Section

```omg
ui.Section(title: String, kid)
```

A title over the widget that belongs to it.

## form

```omg
ui.form(widgets: List)
```

Widgets below one another, each with its name to the left.

```omg
ui.form([ui.Field("Name"), ui.Number("Age", 0, 150, 30)])
```

## labelled

```omg
ui.labelled(widget)
```

A widget with its name above it.

## Label

```omg
ui.Label(text: String)
```

A line of text; `set_text(text)` changes it. `kind` is how it looks: "body", "strong",
"small", "title", "heading" or "code".

## paragraph

```omg
ui.paragraph(says: String)
```

A text that takes as many lines as it needs.

## Line

```omg
ui.Line()
```

A thin line between things.

## Picture

```omg
ui.Picture(image: List, name: String := "")
```

A picture, as `load_picture` gives it, and what it is called for somebody who cannot
see it. It keeps its shape, whatever room it has.

## Progress

```omg
ui.Progress(name: String, at: Int | Float := 0)
```

How far something has come: `at` is from 0 to 1, or -1 when nobody knows. `set_at(n)`
moves it.

## Button

```omg
ui.Button(text: String, fn: Proc? := none)
```

A button. `fn` is called without a value when it is pushed. With `primary` it is the one
in colour, which Enter pushes too; with `danger` it is red. `icon` is the name of a
picture on it, `flat` leaves its edge away.

## Toggle

```omg
ui.Toggle(text, on := false, fn := none)
```

A button that stays down while something is on. `fn` is given true or false.

## Check

```omg
ui.Check(text: String, on: Bool? := false, fn: Proc? := none)
```

Something to tick. `fn` is given true or false, `on` says which it is, and `set_on(yes)`
changes it.

## Switch

```omg
ui.Switch(text: String, on: Bool? := false, fn: Proc? := none)
```

The same as a `Check`, as a switch.

## Radio

```omg
ui.Radio(name: String, options: [String], at: Int := 0, fn: Proc? := none)
```

Several things of which one is chosen, all of them to be seen. `fn` is given the number
of the chosen one, from 0, and `at` holds it.

## Choice

```omg
ui.Choice(name: String, options: [String], at: Int := 0, fn: Proc? := none)
```

The same as a `Radio` in little room: the others are seen when it is opened.

## Slider

```omg
ui.Slider(name: String, low: Int | Float, high: Int | Float, at: Int | Float, fn: Proc? := none)
```

A number from `low` to `high`, chosen by sliding. `fn` is given the number, and `at`
holds it. `step` is how far it goes at once; `shows` is a proc that makes the text for
a number.

## Number

```omg
ui.Number(name: String, low: Int, high: Int, at: Int, fn: Proc? := none)
```

A whole number from `low` to `high` that can be typed. `fn` is given the number, and `at`
holds it.

## Field

```omg
ui.Field(name: String, text: String := "", fn: Proc? := none)
```

A line to type into: its name, what stands in it at first, and `fn`, which is given the
field whenever it changes. `text()` is what stands in it and `set_text(text)` changes
that.

- `hint`: shown while it is empty
- `secret`: dots in place of letters
- `limit`: at most so many characters
- `readonly`: it can be read and copied only
- `on_enter`: a proc that is called for the key Enter
- `set_bad(text)`: say below it what is wrong with it, "" for nothing

## Area

```omg
ui.Area(name: String, text: String := "", fn: Proc? := none)
```

Many lines to type into, otherwise as a `Field`. `wrap` is whether long lines go on
below, `numbers` shows the number of each line.

## List

```omg
ui.List(name, items := [], fn := none)
```

A list of texts of which one can be chosen; with `many` several. `at` is the row that is
chosen, `picks()` gives all of them, and `set_items(items)` changes the list. `fn` is
given the list when another row is chosen, and `on_open` when one is clicked twice.

## Table

```omg
ui.Table(name, columns, rows := [], fn := none)
```

Rows of values below the names of columns, which are made with `column`. A click on a
name sorts by it. `at`, `picks()`, `fn` and `on_open` are as in a `List`, and `set_rows(rows)`
changes what is in it.

```omg
ui.Table("Songs", [ui.column("Title"), ui.column("Minutes", 80)], [["So What", 9]])
```

## column

```omg
ui.column(title: String, width: Int := 0): Dict
```

A column of a `Table`: its name, and how wide it is, 0 for what is left over.

## MenuBar

```omg
ui.MenuBar(menus: [List])
```

The menus at the top of a window: `ui.MenuBar([["File", items], ["Help", items]])`. The
items are made with `item`, `tick`, `more` and `line`. In place of a list of items there
may be a proc that gives one.

## item

```omg
ui.item(text: String, key: String := "", fn: Proc? := none): Dict
```

Something in a menu: its text, a key that does the same, such as "Ctrl+S" or "" for none,
and what it does.

## tick

```omg
ui.tick(text: String, on: Bool, fn: Proc): Dict
```

Something in a menu that is on or off. `fn` is given which of them it becomes.

## more

```omg
ui.more(text: String, items: [Dict] | Proc): Dict
```

A menu in a menu.

## line

```omg
ui.line(): Dict
```

A line between the items of a menu.

## message

```omg
ui.message(win, title: String, says: String, kind: String := "info"): Dict
```

Tell something in a dialog. `kind` is "info", "warning" or "error". Like all dialogs it
comes back at once and is answered later: what has to wait for the answer stands in the
proc that is given to it.

## confirm

```omg
ui.confirm(win, title: String, says: String, yes: String, danger: Bool, fn: Proc): Dict
```

Ask whether to do something. `yes` is the word on the button, which is red with `danger`;
`fn` is called only if it is pushed.

```omg
ui.confirm(win, "Delete 3 files?", "They cannot be brought back.", "Delete", true, remove)
```

## prompt

```omg
ui.prompt(win, title: String, name: String, start: String, yes: String, fn: Proc): Dict
```

Ask for a line of text. `name` stands beside the field and `start` in it; `fn` is given
what was typed.

## dialog

```omg
ui.dialog(win, title: String, content, buttons: [List], on_cancel: Proc? := none): Dict
```

A dialog with any widget in it. `buttons` is a list of [text, fn, kind], where the kind is
"primary", "danger" or "".

## open_file

```omg
ui.open_file(win, options: Dict, fn: Proc): Dict?
```

Ask for a file that is there. `fn` is given its path. `options` may have `title`,
`folder`, `many` (several files: `fn` is given a list) and `kinds`.

```omg
ui.open_file(win, {kinds: [["Texts", [".txt", ".md"]], ["All files", []]]}, open)
```

## save_file

```omg
ui.save_file(win, options: Dict, fn: Proc): Dict?
```

Ask where to save a file. `fn` is given the path. `options` may have `title`, `folder`,
`name` and `kinds`. If the file is there already, it is asked whether to replace it.

## choose_folder

```omg
ui.choose_folder(win, options: Dict, fn: Proc)
```

Ask for a folder. `fn` is given its path.

## choose_color

```omg
ui.choose_color(win, place: List, now: Int, none_text: String, fn: Proc)
```

Ask for a colour, a number such as 0xd9302c. The table of colours opens beside the place
[x, y, w, h]; `now` is the colour that is chosen at first. With a text as `none_text` the
answer can also be -1, for no colour.

## load_picture

```omg
ui.load_picture(path: String): List
```

Read a picture from a PNG, JPEG, GIF or WebP file, for `Picture` and `icon_of`.

```omg
ui.Picture(ui.load_picture("cat.png"), "a cat")
```

## icon_of

```omg
ui.icon_of(picture: List): Dict
```

A picture for wherever the name of an icon can stand.

## Widget

```omg
ui.Widget()
```

What every widget is. For one of your own, extend it: tools/ui/README.md in the
repository shows how.

## Drawing

```omg
ui.Drawing(w: Int, h: Int, draw: Proc, name: String := "")
```

Room to draw in, `w` wide and `h` high: `draw` is given its place in the
window, x, y, w and h, and paints there with `ui.canvas`. After `redraw()` it does so again.

```omg
alloc level := ui.Drawing(200, 20, proc(x, y, w, h) {
    ui.canvas.fill(x, y, w, h, ui.color.line)
    ui.canvas.fill(x, y, w // 2, h, ui.color.accent)
})
```

## canvas

```omg
ui.canvas
```

What draws: `fill(x, y, w, h, color)`, `frame(x, y, w, h, thick, color)`,
`polygon(points, color)`, `gradient(...)` and more. Colours are numbers such as 0xd9302c.

## write

```omg
ui.write(text: String, x: Int, y: Int, kind: String := "body", color: Int? := none): Int
```

Write a line of text while drawing, with its upper left corner at x and y, and give the
x behind its end. `kind` is one of the kinds of text of the theme: "body", "strong",
"small", "heading", "title" or "code".

```omg
ui.write("Monday", x, y, "small", ui.color.muted)
```

## text_size

```omg
ui.text_size(text: String, kind: String := "body"): [Int]
```

How wide and how high a line of text is: `[w, h]`.

## color

```omg
ui.color
```

The colours of the theme by their names: `window`, `text`, `muted`, `line`, `accent`.

## px

```omg
ui.px(n)
```

How many pixels `n` is on this screen.

## apply

```omg
ui.apply(scale: Int | Float, theme: String): Bool
```

Make everything larger or smaller (1 is the usual size) and choose the colours: "light",
"dark", "strong-light" or "strong-dark". Without this it is the scale of the screen, or
what the environment variables OMG_SCALE and OMG_THEME say. Call it before the window is made.

## use_wishes

```omg
ui.use_wishes(): Bool
```

The scale and the theme from the environment or the screen, once more.

## save_picture

```omg
ui.save_picture(win, path: String)
```

Save what a window shows as a picture. It need not be open, and no screen is needed,
so this is also how a program with a window can be tested.

```omg
win.tick()
ui.save_picture(win, "window.png")
```
