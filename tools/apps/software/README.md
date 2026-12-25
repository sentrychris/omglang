# Software

A window to find, install, update and remove programs. It does what
[`omg-pkg`](../../../docs/13-packages.md) does on a command line, with
the same files: what one of them installs, the other one shows.

```sh
bin/omg --build tools/apps/software/software.omg software
./software
```

| Page | |
| ---- | - |
| All programs | Everything in your sources. The search looks at names and descriptions |
| Installed | What is installed for you, and how many updates there are. "Update all" installs them one after the other |
| Sources | Where programs come from. Adding one shows its key first and asks whether you trust it |

There is no store that OMG runs, and no source is there at the
beginning. [Making one](../../../docs/13-packages.md#running-a-source)
takes a directory and a web server.

Packages are source code, so installing means building here, for which
`omg` has to be in `PATH` or its place in the variable `OMG`. The window
starts a second copy of itself for that, and for everything that waits
for the network. Stop ends it, and what was installed before stays as it
was. The compiler that it had started finishes the program it was at,
which is then thrown away.

The window asks before a program takes the place of another one: a
command with the same name in `PATH`, an entry in the menu of the desktop,
or the same package from another source. It never writes over a file that
no package has put there.

F5 reads the lists of the sources again, Ctrl+F goes to the search.

| File | |
| ---- | - |
| [`software.omg`](software.omg) | Opens the window, or does the work without one |
| [`window.omg`](window.omg) | The pages and the buttons |
| [`work.omg`](work.omg) | What takes time, and how the window hears about it |

`tests/run.sh software` tests it. Not there yet: installing for everybody
on the computer (`omg-pkg install --prefix /opt` does that), and pictures
of programs before they are installed.
