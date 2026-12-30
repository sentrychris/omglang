# Examples

Run one with `omg examples/NAME.omg`, or `bin/omg examples/NAME.omg` in the repository.

## Programs that do something useful

About a hundred lines each, with nothing but the [standard library](../docs/std/README.md):
good to read after the [guide](../docs/guide/README.md), and to change into what you need.

| | | shows |
| --- | --- | --- |
| [`access_log.omg`](access_log.omg) | a report of the log of a web server | options, patterns, counting, tables |
| [`site.omg`](site.omg) | a web site out of a folder of Markdown | files, replacing with a proc, making HTML |
| [`duplicates.omg`](duplicates.omg) | files that are there more than once | going through folders, checksums, groups |
| [`flashcards.omg`](flashcards.omg) | learn the words in a `.csv` file | questions in a terminal, dates, keeping data as JSON |
| [`chat.omg`](chat.omg) | a chat in the browser, for everybody who opens the page | a server, WebSockets, many connections at once |
| [`talk.omg`](talk.omg) | talk to others, from one terminal to another | tasks: many connections and a keyboard at once, time limits, the end of all |
| [`habits.omg`](habits.omg) | a window: what you want to do every day | widgets, drawing, saving at once |

`data/` has something to try them on.

## Small ones, for one thing each

| | |
| --- | --- |
| [`hello_world`](hello_world.omg), [`assignment`](assignment.omg), [`dictionaries`](dictionaries.omg), [`floats`](floats.omg), [`bitwise`](bitwise.omg) | values |
| [`higher_order`](higher_order.omg), [`oop_shapes`](oop_shapes.omg), [`import_modules`](import_modules.omg), [`stdlib_tour`](stdlib_tour.omg) | procs, classes, modules |
| [`file_ops`](file_ops.omg), [`permissions`](permissions.omg) | files |
| [`merge_sort`](merge_sort.omg), [`prime_sieve`](prime_sieve.omg), [`matrix_ops`](matrix_ops.omg), [`maze_solver`](maze_solver.omg), [`rot_13`](rot_13.omg), [`tabula_recta`](tabula_recta.omg), [`hex_to_rgb`](hex_to_rgb.omg) | well-known problems |
| [`stack_vm`](stack_vm.omg), [`stack_vm_and_asm`](stack_vm_and_asm.omg) | a small machine that runs programs |
| [`donut`](donut.omg), [`samurai`](samurai.omg) | pictures in the terminal |
| [`ffi_demo`](ffi_demo.omg), [`win32_window`](win32_window.omg) | libraries in C, without a compiler |
| [`games/`](games) | games for the terminal |
