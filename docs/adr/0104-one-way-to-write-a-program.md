# 104. One way to write a program, and `omg --fmt` writes it

2026-12-29. Accepted; built.

## Context

`omg --fmt` puts four spaces for every bracket that is open and takes the blanks from the ends of lines. Everything else
stays: `x:=a+b`, `f( x,y )`, `{ a : 1 }` and five empty lines are "formatted". The guide says that `--fmt` is OMG's black
and prettier, and "Prove OMG with real-world programs" has it on the list of what a team would miss at work (row 13). Two
people who write one program argue about spaces, or their changes are full of them.

It is written three times: in `src/omg.omg` for the command, in `tools/lsp/format.omg` for editors, and in
`tools/dev/omg-fmt.omg`, which uses the second. The first two have been different before.

The repository says what the style is. All 2,668 programs in it were counted: 1,936,568 pairs of tokens that stand next to
each other, of 898 kinds. Nearly every kind is written in one way nearly everywhere.

## Decision

**There is one style, without options, and `omg --fmt` writes all of it, except where a line ends.** That is up to who
writes the program, as in Go. Two programs that differ only in spaces inside their lines and in empty lines come out the
same, with one exception: columns (below).

| What | How it is written |
| ---- | ----------------- |
| Indentation | Four spaces deeper than the line with the bracket around it, however many brackets that one opened. A line that begins by closing brackets is as deep as the line that opened them. What goes on behind an operator at the end of a line is four deeper, if no bracket does that already. The block of an `if` over several lines is as deep as that of an `if` in one. |
| Signs with two sides | One space on each side: `a + b`, `x := 1`, `n += 1`, `a ? b : c`, `x \|> f`. None around `..`, `..=`, `.` and the `:` of `a[1:n]`. |
| Signs with one side | Nothing behind them: `-x`, `~x`, `f(*rest, **named)`. |
| Brackets | Nothing inside `( )` and `[ ]`, and inside the `{ }` of a dict and of a type: `{a: 1}`, `{}`. One space inside the braces of a block: `{ return x }`, `except e { }`. Nothing before the `(` of a call or the `[` of `a[i]`. |
| `,` and `:` | Nothing before, one space behind. |
| `?` of a type | Nothing before: `Int?`. |
| Statements in one line | One space between them. |
| Comments behind code | Two spaces before the `#`. |
| Empty lines | One at most. None behind a line that opens a bracket, before one that closes it, and at the end. |
| Ends of lines | No blanks, `\n`. The file ends with one. |
| Strings, comments, f-strings | As they are, also what is in the `{ }` of an f-string. Comments keep the words, spaces and signs behind their `#`. |

**Columns stay.** A program may put things below each other, and what is below each other now is so afterwards:

- `:=` in lines that follow each other, with only comments and empty lines between them. When a name has become too long
  for the column, all of them move.
- Comments behind code in lines that follow each other, and the lines with nothing else in which such a comment goes on.
- In a table, what begins below or above something of its sort in the next line, and numbers that end there.

More than one space that puts nothing below anything becomes one. So does the space before a `:=` that has no neighbour in
its column any more.

**It cannot break a program.** Before a file is written, the tokens of the old text and of the new one are compared, and
all that is no blank, comments too. With a difference nothing is written and the command says that this is a mistake in OMG. A file with a syntax error is not
touched either: the error is shown as by `omg FILE`, the other files are done, and the command ends with 1. (Until now such
files were indented by the brackets that they happened to have.) Formatting twice is the same as once.

**What it takes.** `omg --fmt FILE...` as before; also a folder, for all `.omg` files in it and in the folders in it; and
`-`, for a program on stdin that is written to stdout, which is what Vim, Helix and the like want from a formatter.
`--check` still changes nothing, names the files and ends with 1.

**There is one formatter**, `src/format.omg`. The command, the language server and `tools/dev/omg-fmt.omg` use it. It reads
tokens and not the tree, because the tree has neither comments nor empty lines. What a sign means it sees from what stands
around it: whether `-` has something on its left, whether `{` stands behind a value, whether a `?` waits for its `:`.

## Why not something else

- *Breaking lines too, as black, prettier and rustfmt do.* Then it alone decides what a program looks like, and also what a
  table, a matrix or a chain of conditions looks like, which it does badly without knowing what they are for. All of these
  have comments that turn them off, and Go has neither the one nor the other. It could be added later: a text that is
  formatted by this one has nothing that would be in the way.
- *Options, for the number of spaces or tabs.* Then there are as many styles as projects again. Editors may still show and
  insert another unit; the language server takes theirs.
- *Taking columns apart.* Of the 19,600 lines of the repository with a comment behind code, 12,000 have it in one column
  with the next line or the one before, and nobody who made a table wants it gone. gofmt makes columns where there were none; this one only keeps them, so that a line that changes does not change
  its neighbours unless they were made to stand together.
- *Two spaces between statements in a line.* They are found 210 times, one space 560 times.
- *Asking the tree what a sign means, which would be certain.* Then a program that is not finished could not be
  formatted by an editor, and tree and comments would have to be brought together again. Where the tokens are read
  wrongly, a space is wrong, and nothing else: the comparison sees to that.

## Consequences

- 2,500 of the 1.1 million lines in the repository change, in 394 files, 850 of them only in their indentation: code from
  before there was a formatter. They are changed once, in a commit that does nothing else, when no other work on these
  files waits. `tests/places/cases.omg` and `errors.omg` are left out: their comments point at columns.
- After that `omg --fmt --check` over the repository can be a test, so that it stays that way.
- New syntax needs a case in `tests/fmt/cases.txt`, and `meanings()` in `src/format.omg` has to know a sign that gets another
  meaning. A sign that the formatter does not know is caught by the comparison: the file is left as it is.
- Before 1.0 the style may still change. After it, a change of the style changes the files of everybody who has a
  `--check` in their tests. After 1.0 the style changes only with a new Y of X.Y.Z (ADR 83), never with a Z, and the
  changelog names it under *Can break a program*. A repair of the formatter that gives another text for a program which
  was formatted before counts as such a change too.
