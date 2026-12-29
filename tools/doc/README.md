# omg-doc: a manual whose examples are run

`omg-doc` makes a page of Markdown from the comments of each module of the standard
library, and runs the examples in them. It also runs the programs in pages that were
written by hand: the guide, the language tour, this repository's README. So nothing in the
manual says what is no longer true.

```sh
bin/omg tools/doc/omg-doc.omg --out docs/std --contents tools/doc/std.toml std/*.omg      # make the pages
bin/omg tools/doc/omg-doc.omg --is-made docs/std --contents tools/doc/std.toml std/*.omg  # are they up to date?
bin/omg tools/doc/omg-doc.omg --test std/str.omg std/list.omg    # run the examples in comments
bin/omg tools/doc/omg-doc.omg --test docs/guide/*.md             # run the programs in pages
bin/omg tools/doc/omg-doc.omg --with "bin/omg --vm" --test std/str.omg
```

`tests/run.sh manual` does all of this. After a change to a comment in `std/`, make the
pages again and commit them with it. The modules are used from `bin/std`: run
`scripts/build.sh` first, or copy the one you changed there.

It works for modules of your own as well.

## Comments of a module

```omg
;;;omg

# std/str.omg: working with text.
#
#     import "std/str" as str
#
#     str.trim("  Ada ")               # "Ada"
#
# More about all of it, in Markdown.

# The text without the blanks at both ends.
#
#     str.trim("  Ada ")               # "Ada"
proc trim(s: String): String {
```

- The comment at the top of the file is the introduction. Its first paragraph, behind the
  name of the file, says what the module is for; it is also the line in the contents.
- The comment directly above a proc, a class, a method or a value is what the page says of
  it. Its first sentence is the line in the table at the top, so it has to say what the
  thing is or gives.
- A name that begins with `_` is private and gets no place in the page, and neither does a
  method without a comment.
- `alloc Button := _ui.Button` takes something over from another file: the page shows how
  it is called there.
- A new module of `std/` gets a place in a group of [`std.toml`](std.toml).

## Examples in comments

Lines that are indented by four, with a blank line before them, are an example:

| | |
| --- | --- |
| `EXPRESSION    # VALUE` | The two have to be equal and of the same kind. `VALUE` is OMG as well: `"Ada"`, `[1, 2]`, `none`. |
| `EXPRESSION    # ValueError` | It has to raise an error of this kind. |
| `#         # VALUE` on the next line | The same, for a value that is long. |
| any other line | It only has to run. |
| `# (not run)` | What comes after it is shown and not run: a window, a server, a file that nobody has. |

All examples of one comment are one program, which runs in an empty folder. The module and
`import` lines of the introduction are there.

## Programs in pages

A block that begins with ```` ```omg ```` is a program. It has to run, and `omg --check`
may have nothing to say about it. Where `emit EXPRESSION    # VALUE` stands in it, that has
to be the line that it prints there. A block ```` ```output ```` behind it is all that it
prints, and `...` in there stands for anything.

In a block ```` ```console ```` a line `$ COMMAND` is run by the shell, and what stands
below it is what it says. `omg` is the one that is tested.

All blocks of a page run in one folder, one after the other. A service in a page listens on
port 8080; the test puts another number everywhere, which is free. A comment above a block, which
nobody sees in the page, says more about it:

| | |
| --- | --- |
| `<!-- file: notes.txt -->` | Save the block under this name. A program is saved and run. |
| `<!-- input: Ada -->` | What is typed; one of these for each line. |
| `<!-- omg: part -->` | Part of a program: it only has to be written correctly. |
| `<!-- omg: wrong -->` | It has to fail. |
| `<!-- omg: not on a page -->` | A whole program that is not run, only checked: a server that the next block starts, a game. |
| `<!-- omg: window -->` | A whole program with a window, `win`: it is run without a screen, and its window drawn once instead of `win.run()`. |
| `<!-- omg: goes on -->` | A command that does not end: it is left running until the next such command, or the end of the page. |
| `<!-- omg: not tested -->` | Leave it alone. Say why in the text. |

The website reads the same marks: whole programs, which begin with `;;;omg`, get a button
that runs them there, if they are not marked otherwise.

## The parts

`modules.omg` reads the comments, `pages.omg` and `contents.omg` write Markdown,
`examples.omg` turns comments into programs that use `checks.omg`, and `manual.omg` runs the
blocks of pages.
