# Settings

A window for the settings of [the desktop](../../desktop/README.md): how
it looks, the keyboard, date and time, and what computer this is.

```sh
bin/omg --build tools/apps/settings/settings.omg settings
./settings                    # or: ./settings keys
```

On the desktop it opens from the launcher, or from the menu of the right
mouse button on the background.

| Page | |
| ---- | - |
| Look (`look`) | Light or dark, the size of everything from 100 % to 300 %, a colour or a picture for the background |
| Accessibility (`access`) | Few and strong colours, the magnifier, the [screen reader](../../desktop/reader/) with the speed and height of its voice, and [help for hands](../../desktop/README.md#settings): Shift, Ctrl and Alt one after the other, the number pad as a mouse, keys that bounce |
| Keyboard (`keys`) | What is printed on the keys ([116 keyboards](../../desktop/README.md#keyboards)), and which programs the logo key starts together with another one |
| Language (`language`) | One of [18 languages](../../lang/README.md), each called what it calls itself, and how dates and numbers are written in it |
| Date and time (`time`) | 24 or 12 hours, and the time zone, by the name of a place |
| Network (`network`) | How the computer is connected, and its address: given out by the network, or set by hand. Only on OMG OS |
| People (`people`) | Another name and password for yourself, who uses the computer, and who may change the system. Only where the [login service](../../login/) runs |
| This computer (`about`) | The system, the processor, the memory, and since when it is on |

A change counts at once. It is written to `~/.config/omg/desktop.toml`,
where the window server and the shell see it within a second. (Other
programs take a new language when they are started again.) The rest
of that file stays as it is, with its comments, and when somebody changes
it by hand, this window shows that too. If the file is written in a way
that the program does not know, it says so and leaves it alone.

The network belongs to the computer and not to one user, so that page
writes `/etc/network`, when "Use this" is pressed. On OMG OS the login
service does that, and asks for your password first. The kernel ignores the
whole file when one line makes no sense; the window checks each field by
the same rules first. Then the page shows what the kernel says:
that it is checking whether another computer has the address, that one
has, or that all is well ([both files](../../os/README.md)).

| File | |
| ---- | - |
| [`settings.omg`](settings.omg) | Opens the window |
| [`window.omg`](window.omg) | The pages, and what a change does |
| [`colors.omg`](colors.omg) | Squares of colour to choose from |
| [`../../desktop/sound/controls.omg`](../../desktop/sound/controls.omg) | The volumes, the same as in the bar |
| [`network.omg`](network.omg) | Reads and writes the network's files, and knows which addresses can be right |
| [`people.omg`](people.omg) | The page about people |
| [`computer.omg`](computer.omg) | What `/proc` and `/etc` say about the computer |

## Limits

- The date and the time themselves cannot be set.
- There is no page for users yet. It comes with the part of the system
  that it is about.
- Time zones come from the system's own list where it has one, and from
  a table in [`tools/lib/zones.omg`](../../lib/zones.omg) where not. The
  table knows how clocks go from now on, not how they went in the past.
- Linux and OMG OS only, like the desktop.

Tests: `tests/run.sh settings`, and `desktop-shell` for what the desktop
does with the file.
