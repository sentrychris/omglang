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
| Installed | What is installed for you or for everybody, and how many updates there are. "Update all" installs them one after the other |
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

On OMG OS those who may change the system can also install for everybody
who uses the computer, and update and remove such programs. The window asks
for their password the first time, and then has a third copy of itself that
runs as root until the window is closed. That one only gets what the second
one has fetched, and checks it again
([ADR 46](../../../docs/adr/0046-programs-for-everybody.md)). Others see
these programs and can open them. If somebody has a program of their own
that everybody has, too, the window shows their own.

Programs have their pictures also before they are installed: those that
their source has ([more](../../../docs/13-packages.md#running-a-source)).
They are fetched after the lists, when nothing else goes on, and kept.
One that does not come, or is not what was signed, is left out, and the
usual box stands there.

F5 reads the lists of the sources again, Ctrl+F goes to the search.

| File | |
| ---- | - |
| [`software.omg`](software.omg) | Opens the window, or does the work without one |
| [`window.omg`](window.omg) | The pages and the buttons |
| [`work.omg`](work.omg) | What takes time, and how the window hears about it |
| [`everybody.omg`](everybody.omg) | The copy that runs as root, and how the window speaks with it |

`tests/run.sh software` tests it, and `os-system` tries an update for
everybody on the whole system.
