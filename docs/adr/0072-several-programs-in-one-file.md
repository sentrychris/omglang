# 72. Several programs in one file, which looks at its name

2026-12-29. Accepted; built, tested.

## Context

An executable has everything in it that its program imports. That is right for one program that somebody
gets on its own. OMG OS has 75, and 27 of them have a window: each carries the toolkit, the drawing library and the
input methods, 7 MB of code before it does anything of its own. Together they took 466 MB, in which
each proc counted once makes 103. The disk of the system filled up, and a stick that keeps it in memory needs as much
of that. (Measured by the thread that wrote the calendar.)

## Decision

**`omg --build --many LIST OUT` builds several programs into one executable. It is the one whose name it was started
with**, as busybox does it: a link for each. If the name says nothing, the first argument is asked.

**The compiler does it, with nothing new in the bytecode.** It compiles a short start and behind it
the programs, as if that had imported them. What several import is there once, as always. The code of a file at its top level must
run only for programs that import it, directly or through others. So the compiler finds out first which programs
that are for each file, and puts the code behind a test of a variable, set at the start, for that set of
programs. All back ends can do that already.

**Two things may differ from a program of its own**, and the manual says so: an `import` in a block or a proc is carried out
before the statement that has it, since another program may import the same file at its top. And files that
do not import each other may run in another order. Every file still runs after all that it imports.

## Why not something else

- *A shared library* with the toolkit in it. Then what the compiler knows of the program as a whole is
  lost at its border: which kinds of values a proc gets, which are never called, what is always set. That is what makes
  programs fast and small. And an executable without anything beside it is something we like.
- *One OMG program that imports all*, with a table of procs. Tried: every file's top level runs at each start, 45 ms and
  70 MB in place of 4 and 15.
- *Each file's top level as a proc*, called at its first import. That would keep the order exactly. But a variable that
  is set in a proc is not known to be set anywhere else, so every use of it would be tested. As it
  is, the back end leaves the tests of files out of account: whoever can ask for a variable of a file imports it.
- *Packing the files.* gzip makes a third of them. They would have to be unpacked at every start, and their pages could not be shared.

## Consequences

- Measured on x86-64 on 2026-12-29: the 27 programs with a window 64 MB in place of 301, all 75 of OMG OS 114 in place of 466. The calculator
  takes as long to start as by itself (5 to 6 ms with `--help`), a program that does nothing 0.2 ms longer.
- Building all takes 36 s in one process, in place of a few seconds for each that has changed.
- Two programs of one file are the same file for the system: a rule about "which program is it" has to look at the
  name, or at links, and an update replaces all at once.
- Where a program is started with another name than its own (`exec -a`), it is not found. `args[0]` decides.
- Random programs whose files import each other were compared, each by itself and out of the common file. That found a
  mistake in the step that leaves out what nobody needs.
