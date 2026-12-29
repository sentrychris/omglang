<!-- Made from std/term.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/term

Colours, tables and questions in a terminal.

```omg
import "std/term" as term
```

Colours only appear where somebody sees them: when standard output is a terminal, and
the person has not switched them off with the environment variable NO_COLOR. In a file
or a pipe the same text comes out plain, so a program need not ask.

```omg
emit term.paint("done", "bold green")
```

| | |
| --- | --- |
| [`is_terminal`](#is_terminal) | Is this stream a terminal, and not a file or a pipe? |
| [`size`](#size) | How many rows and columns of text fit into the terminal: 24 and 80 where there is none. |
| [`use_color`](#use_color) | Does `paint` give colours? |
| [`paint`](#paint) | A text in a colour. |
| [`plain`](#plain) | A text without colours and other commands for the terminal. |
| [`width`](#width) | How many columns a text takes in a terminal. |
| [`pad`](#pad) | A text with blanks up to `columns` columns. |
| [`table`](#table) | Rows of values as a text in columns. |
| [`ask`](#ask) | Ask something and give back what is typed, without blanks around it. |
| [`confirm`](#confirm) | Ask something that is answered with yes or no, as often as it takes. |
| [`choose`](#choose) | Ask for one of several things: they are listed with a number each, and the number is typed. |
| [`secret`](#secret) | Ask for a password: what is typed is not shown. |
| [`Progress`](#progress) | A line that shows how far something long has come. |
| [`Progress.step`](#progressstep) | One more is done, or `by`. |
| [`Progress.end`](#progressend) | Take the line away. |

## is_terminal

```omg
term.is_terminal(stream: Int := 1): Bool
```

Is this stream a terminal, and not a file or a pipe? 0 is standard input, 1 standard
output and 2 the errors.

## size

```omg
term.size(): Dict
```

How many rows and columns of text fit into the terminal: 24 and 80 where there is none.

```omg
term.size().columns > 0                    # true
```

## use_color

```omg
term.use_color(on: Bool? := none): Bool
```

Does `paint` give colours? Without an argument it only says so. `true` and `false`
switch them on and off, for an option such as `--no-color`.

```omg
term.use_color(false)
term.paint("late", "red")                  # "late"
```

## paint

```omg
term.paint(text: String, how: String): String
```

A text in a colour. `how` is one or more of: `black`, `red`, `green`, `yellow`, `blue`,
`magenta`, `cyan`, `white`, `gray`, the same with `on_` in front for what is behind the
text, and `bold`, `dim`, `italic`, `underline`, `inverse`, `strike`.

```omg
term.use_color(true)
term.paint("late", "bold red")             # "\x1b[1;31mlate\x1b[0m"
term.paint("late", "loud")                 # ValueError
```

## plain

```omg
term.plain(text: String): String
```

A text without colours and other commands for the terminal.

```omg
term.plain("\x1b[31mlate\x1b[0m")          # "late"
```

## width

```omg
term.width(text: String): Int
```

How many columns a text takes in a terminal. Colours take none, the characters of East
Asia and most emoji two, and accents that are characters of their own none.

```omg
term.width("late")                         # 4
term.width("東京")                          # 4
term.width("\x1b[31mlate\x1b[0m")          # 4
```

## pad

```omg
term.pad(text: String, columns: Int, side: String := "left"): String
```

A text with blanks up to `columns` columns. `side` says where the text is: "left",
"right" or "center". One that is longer stays as it is.

```omg
term.pad("Ada", 6) + "|"                   # "Ada   |"
term.pad("36", 6, "right")                 # "    36"
```

## table

```omg
term.table(rows: List, options: Dict := {}): String
```

Rows of values as a text in columns. The first row is the heading. Columns in which all
is numbers stand on the right. In place of rows a list of dicts will do: its keys are
the heading then. An end of a line within a value becomes a blank.

```omg
term.use_color(false)
term.table([["name", "age"], ["Ada", 36], ["Bo", 9]])
    # "name  age\nAda    36\nBo      9"
term.table([{name: "Ada", age: 36}])       # "name  age\nAda    36"
```

Options: `head: false` when the first row is no heading, `gap` for the number of blanks
between columns (2).

## ask

```omg
term.ask(question: String, other: String := ""): String
```

Ask something and give back what is typed, without blanks around it. `other` is the
answer when nothing is typed, and at the end of the input.

```omg
alloc name := term.ask("What is your name?", "nobody")
```

## confirm

```omg
term.confirm(question: String, other: Bool := false): Bool
```

Ask something that is answered with yes or no, as often as it takes. `other` is the
answer when nothing is typed.

```omg
if term.confirm("Remove all of it?") { files.remove_tree("notes") }
```

## choose

```omg
term.choose(question: String, things: List)
```

Ask for one of several things: they are listed with a number each, and the number is
typed. Gives the thing, or none if nothing is typed.

```omg
alloc size := term.choose("Which size?", ["small", "medium", "large"])
```

## secret

```omg
term.secret(question: String): String?
```

Ask for a password: what is typed is not shown. Gives none if it is given up with
Ctrl-D. Where there is no terminal, it is a line of standard input.

```omg
alloc password := term.secret("Password:")
```

## Progress

```omg
term.Progress(total: Int, label: String := "")
```

A line that shows how far something long has come. It is written to the terminal behind
the errors, over itself; where that is a file or a pipe, nothing is written.

```omg
alloc bar := term.Progress(3, "reading")
for name in ["a", "b", "c"] { bar.step(name) }
bar.end()
```

## Progress.step

```omg
step(what: String := "", by: Int := 1)
```

One more is done, or `by`. `what` is shown behind the bar.

## Progress.end

```omg
end()
```

Take the line away.
