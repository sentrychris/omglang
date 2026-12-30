# 11. A program with a window

Not everything belongs in a terminal. [`std/ui`](../std/ui.md) makes windows that look and work
the same on Linux, macOS and Windows. On Linux and Windows they need nothing that is not there
already; on a Mac install [XQuartz](https://www.xquartz.org) first.

## Sharing a bill

<!-- omg: window -->
```omg
;;;omg
import "std/str" as str
import "std/ui" as ui

proc update(_) {
    alloc amount := str.to_float(bill.text())
    bill.set_bad(amount == none ? "a number, such as 12.50" : "")
    alloc whole := (amount ?? 0.0) * (100 + tip.at) / 100
    result.set_text(f"With {tip.at} % tip: {whole / people.at:.2} each")
}

alloc bill := ui.Field("Bill", "48.50", update)
alloc tip := ui.Slider("Tip", 0, 30, 10, update)
alloc people := ui.Number("People", 1, 20, 2, update)
alloc result := ui.Label("")

alloc win := ui.Window("Share a bill")
win.show(ui.set(ui.Column([ui.form([bill, tip, people]), result]), {pad: 16, gap: 12}))
update(none)
win.run()
```

![A window with a field for the bill, a slider for the tip, a number for the people, and the
result below](pictures/bill.png)

A program with a window does not go from top to bottom and end. It sets the window up, and
`win.run()` waits there until it is closed. In the meantime the window calls your procs:
whenever somebody types into the field, moves the slider or changes the number, it calls
`update`, because that was handed to all three.

- **Widgets** are the parts of a window. `ui.Field` is a line to type into, `ui.Slider` a
  number to slide, `ui.Number` one to type, `ui.Label` a text.
- **A Column** puts widgets below one another, a `ui.Row` next to one another. `ui.form` is a
  column in which each has its name to the left. A window shows one widget, and that holds the
  others.
- **`ui.set`** changes how a widget looks and gives it back: `pad` is the room around it, `gap`
  the room between its parts.
- `set_bad` marks a field and says what is wrong with it. Do not show a dialog for every
  mistake; people are in the middle of typing.

The window can be used from the keyboard, and screen readers can read it, without anything
from you except good names.

## Buttons, lists and questions

A list that things can be put on and taken off:

<!-- omg: window -->
```omg
;;;omg
import "std/ui" as ui

alloc wanted := ["milk", "bread"]

proc add() {
    if what.text() == "" { return }
    append(wanted, what.text())
    things.set_items(wanted)
    what.set_text("")
}

proc remove() {
    alloc at := things.at
    if at < 0 { return }
    ui.confirm(win, "Remove it?", f"'{wanted[at]}' goes off the list.", "Remove", true, proc() {
        list_pop(wanted, at)
        things.set_items(wanted)
    })
}

alloc what := ui.Field("What to buy")
alloc things := ui.set(ui.List("Things", wanted), {grow: 1})
alloc buttons := ui.Row([ui.Button("Add", add), ui.Button("Remove", remove)])

alloc win := ui.Window("Shopping", 320, 360)
win.shortcut("Ctrl+D", remove)
win.show(ui.set(ui.Column([what, buttons, things]), {pad: 16, gap: 12}))
win.run()
```

`grow: 1` gives the list all room that is left when the window is made larger. A dialog does not
stop the program: `ui.confirm` returns at once, and calls the last proc when somebody chose
"Remove".

## Drawing yourself

`ui.Drawing` is a widget that you paint. Its proc is given the place where it stands:

<!-- omg: window -->
```omg
;;;omg
import "std/ui" as ui

alloc spent := [["Mon", 12], ["Tue", 30], ["Wed", 8], ["Thu", 21], ["Fri", 45]]

# A bar for each day, in the room that begins at x and y.
proc draw(x, y, w, h) {
    alloc width := w // length(spent)
    for i, [day, amount] in spent {
        alloc high := amount * (h - 24) // 50
        ui.canvas.fill(x + i * width + 6, y + h - 24 - high, width - 12, high, ui.color.accent)
        ui.write(day, x + i * width + 6, y + h - 20)
    }
}

alloc win := ui.Window("Spent this week")
win.show(ui.set(ui.Column([ui.Drawing(320, 180, draw, "What was spent each day")]), {pad: 16}))
win.run()
```

![Five blue bars, for Monday to Friday](pictures/spent.png)

Places count from the upper left corner, `y` downwards. `ui.color` has the colours that the
theme uses, light or dark. When the numbers change, call `redraw()` of the widget.
`win.every(1000, proc)` calls a proc each second, for a clock or a game.

## Give it away

`omg --build --window shopping.omg shopping` makes one file of it, and `--target windows-x64` one for
Windows. `--window` is for Windows alone: without it an empty terminal opens beside the window when
the program is started with a double click.

`--icon shopping.png` gives it a picture, a square PNG of 256 x 256 pixels. For a Mac, call it `Shopping.app`:
[then it is a program](../01-quickstart.md#macos) for the Finder and the Dock.

Only the letters are not in that file. On another computer the program takes the fonts that are
there, and looks a little different with them. To have it the same everywhere, put the folder
`fonts` beside the program (or into `Shopping.app/Contents/Resources`, before you build it). It is in `bin/tools/draw/` where you installed OMG, and in
`tools/draw/` of the repository. You may give these fonts to anybody, with their licences, which
lie among them.

`ui.save_picture(win, "shopping.png")` after `win.tick()` in place of `win.run()` draws the
window into a file, without a screen. That is how the pictures on this page were made, and it
is good for tests.

## Try it yourself

Make a window that shows the time, large, and changes each second.

<details>
<summary>An answer</summary>

<!-- omg: window -->
```omg
;;;omg
import "std/time" as time
import "std/ui" as ui

proc now() { return time.format(time_ms(), "%H:%M:%S") }

alloc clock := ui.set(ui.Label(now()), {kind: "title"})
alloc win := ui.Window("Clock")
win.show(ui.set(ui.Column([clock]), {pad: 32}))
win.every(1000, proc() { clock.set_text(now()) })
win.run()
```

</details>

Next: [classes](12-classes.md)
