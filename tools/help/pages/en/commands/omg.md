# omg

Runs programs that are written in OMG, and makes programs of them that run
by themselves.

    omg PROGRAM.omg [ARGUMENT]...
    omg --build PROGRAM.omg [PROGRAM]

Without anything it reads what you type and says what comes out: a good
place to try something.

- `--build IN OUT`: a program for this machine; `--target windows-x64` one for
  Windows, `--debug` one that debuggers can look into, and `--steps` one in
  which they see every variable at every line
- `--build --many LIST OUT`: several programs in one file, which is much smaller
  than one for each when they share much. LIST has a name and a source on each
  line; the program is the one whose name the file, or a link to it, has when it
  is started
- `-e CODE`: runs what stands here
- `--check FILE`: looks for mistakes, and does not run it
- `--fmt FILE`: puts a source in order; `--check` before the name only looks
  whether it is
- `--doc NAME`: says what something does: `length`, `for`, `list` for a module of
  the library, `list.sort` for something in it. Any other word is looked for
- `--test FOLDER`: runs the tests in files that end with `_test.omg`: each proc
  whose name begins with `test_`. `--only TEXT` before the folder runs those with
  this text in their names, and `--all` names those that pass too
- `--profile FILE`: runs it, and says where the time went
- `--emit-js IN OUT`, `--emit-c IN OUT`: writes it as JavaScript or C
- `--vm FILE`: runs it step by step, which is slower
- `--version`: says which one this is
- `--help`: lists the rest

## Examples

    omg -e 'emit 6 * 7'
    omg --build hello.omg hello && ./hello

The guide [Writing programs](../guides/programming.md) begins at the beginning.
