# Presentations (begun)

**There is no program yet.** This folder can read `.pptx`, `.odp` and `.fodp`, draw the slides, and write
`.pptx`. The window, writing `.odp`, showing slides on a projector, printing, help and translations are missing.
It was left here on 2026-12-29, when all work went to the language, and it is on the branch
`claude/project-thread-e5yw0n` only. Item G68 of the [backlog](../../../BACKLOG.md); ADR 70 is kept free for its decision,
which is written below and not in docs/adr yet.

```omg
import "tools/apps/slides/files.omg" as files
import "tools/apps/slides/scene.omg" as scene
import "tools/apps/slides/to_pptx.omg" as to_pptx

alloc r := files.read("talk.pptx")         # {deck, lost, kind}
alloc pages := scene.document(r.deck, true).pages     # drawn by tools/print/lib/paper.omg
alloc bytes := to_pptx.written(r.deck)
```

`bin/omg --build tests/slides/look.omg look` makes a program that turns slides into pictures: `look -o PREFIX FILE`.

## The files

| | |
| --- | --- |
| `model.omg` | what a presentation is; read its head first. Nothing in it is changed in place |
| `files.omg` | opens a file of any kind |
| `pptx.omg`, `drawing.omg` | reads `.pptx`: slides, layouts and masters; shapes, fills, lines and text |
| `odp.omg`, `odg.omg`, `odc.omg`, `enhanced.omg` | reads `.odp`: slides, what it calls drawings, charts, shapes that are formulas |
| `to_pptx.omg`, `to_drawing.omg`, `ready.omg` | writes `.pptx` |
| `scene.omg` | a slide as something to draw: for the screen, for paper, for PDF |
| `geometry.omg`, `presets.omg`, `make_presets.omg` | the 187 shapes that PowerPoint knows by name ([licence](presets-LICENSE.txt)) |
| `curves.omg`, `bends.omg` | paths, and text along a curve |
| `tints.omg`, `fills.omg`, `patterns.omg`, `pens.omg` | colours of a theme, gradients, pictures, patterns, lines with ends |
| `body.omg`, `make_text.omg` | text in a shape, laid out by the word processor's `flow` |
| `tables.omg` | tables and their looks |
| `charts.omg`, `figures.omg`, `chart_ink.omg` | charts: what they say, numbers as text, drawing. Free of slides, so the spreadsheet can use them |

Other folders were changed for it: the word processor lets another program say how letters look
(`dress` in its `paint.omg`), printing can draw shapes, gradients and shadows, and
`tools/lib/parts.omg` can change some parts of a zipped document and keep the others (`Changes`).

## How it saves

What nobody changed is kept byte for byte. A presentation has an `origin` with the whole package in memory, and every
slide, layout, master and shape has `from`: its part, where each of its pieces begins, and what it said at first (`was`).
If the number `v` of a thing is the same as in `from`, its XML is taken as it is. If not, each piece (name, place and
look, style, text, table, picture) is taken as it is when it still says the same, or written from the model.
So a shape that was only moved keeps what this program knows nothing of. Parts that nothing leads to any more are left
out by `sweep()`. Steps of an animation stay as long as all shapes that they move are there.

Whoever changes a deck gives a new `v` to what is changed and to all that it is in, and leaves `from` alone.
A copy gets a new `id` and keeps `from` too; `to_pptx` finds other numbers and copies the parts that only one can have.

## How good it is

Measured with the test files of LibreOffice 24.2 on 2026-12-29 (`tests/slides/compare.py`; they do not belong
into this repository). The number is how far two pictures of a slide are apart, 0 to 255 for a pixel.

- `.pptx` as LibreOffice draws them: 475 files, 400 below 5, 289 below 1, mean 4.5. Most of the others are diagrams for which
  the file has no drawing, and three-dimensional shapes.
- `.odp`: 301 files of others, 268 below 5, mean 2.1; 473 converted from `.pptx`, 442 below 5, mean 1.5.
- Saved as `.pptx`: all 474 that can be read look the same afterwards, to us and to LibreOffice, also when every shape is written
  piece by piece. From an `.odp`, 459 of 473 are below 2; charts and diagrams become pictures.
- No file was ever opened in PowerPoint. LibreOffice and python-pptx open what is written.

Known faults: three-dimensional shapes are flat; ink, controls and equations are not shown; a text that has to shrink in an `.odp` gets its size
from us, not from the file; three columns are filled one after the other; connectors of LibreOffice without a path of their own
are straight; white letters on a white shape stay white where LibreOffice makes them dark (tdf141058).

## What comes next, in this order

1. **`to_odp.omg`**, with the same idea: styles that a file has stay, new ones get names of their own. Shapes with a
   name are written as `ooxml-NAME` with their path, so that LibreOffice knows them.
2. **`decks.omg`**: a new presentation from a design made in code, a new slide with the places of its layout, other layouts and
   colours, copies in which lines know the copied shapes (`another()` in `model.omg` does not do that yet).
3. **The window**: a class that takes the `Window`, as in the word processor. Its `Desk` can be the base for typing, but
   there has to be one undo for the whole deck. Colours are kept only as `ink` and fonts as `face`, or a
   change of the theme will not reach them. When a kid of a group changes, the group needs a new `v`, and its
   `inner` has to grow with its place.
4. **Showing**: the whole screen, a second one with the notes and a clock, the ways slides come in (`move`), pointers.
5. Printing with several slides on a page, PDF, the launcher, kinds of files, help in 19 languages, translations, the whole
   system's test.

`tests/slides/README.md` says how it is tested.
