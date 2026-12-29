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
| Look (`look`) | Light or dark, the size of everything from 100 % to 300 % or what suits the screen, a colour or a picture for the background |
| Accessibility (`access`) | Few and strong colours, the magnifier, the [screen reader](../../desktop/reader/) with the speed and height of its voice, [Braille displays](../../desktop/reader/README.md#braille), and [help for hands](../../desktop/README.md#settings): Shift, Ctrl and Alt one after the other, the number pad as a mouse, keys that bounce |
| Keyboard (`keys`) | What is printed on the keys ([118 keyboards](../../desktop/README.md#keyboards)), and which programs the logo key starts together with another one |
| Touchpad (`touchpad`) | Whether a short touch is a click, which way two fingers scroll, whether it is ignored while somebody types, and how fast the pointer goes. Only where [`omg-touchpad`](../../touchpad/README.md) drives one that tells where the fingers are |
| Language (`language`) | One of [19 languages](../../lang/README.md), each called what it calls itself, and how dates and numbers are written in it |
| Date and time (`time`) | 24 or 12 hours, and the time zone, by the name of a place. On OMG OS also who sets the clock: [servers on the network](../../timed/README.md), which ones, how far off it is as they see it, or somebody by hand |
| Network (`network`) | How the computer is connected, and its address: given out by the network, or set by hand. With an adapter for them, also the [wireless networks](../../wifi/README.md). Only on OMG OS |
| Bluetooth (`bluetooth`) | The keyboards, mice and headphones that this computer knows, whether they are here, and getting to know others. Only where the [service for Bluetooth](../../bluetooth/README.md) runs. Whoever sits at the computer may do that, without a password |
| Firewall (`firewall`) | [Who may call this computer](../../os/README.md), in words, and who was turned away lately: a click lets them in. Only on OMG OS |
| Remote login (`remote`) | Whether others can log in with [SSH](../../ssh/README.md), from where, with a password or only with a key, who may, and the keys that let in whoever uses the window. Only on OMG OS |
| People (`people`) | Another name and password for yourself, who uses the computer, and who may change the system. Only where the [login service](../../login/) runs |
| Encrypted disk (`disk`) | The [passwords](../../os/crypt/README.md) that open the disk when the computer starts: another one, one more, a recovery key. Only where the files are encrypted |
| Updates (`updates`) | Which [two systems](../../os/update/README.md) are on the disk; install an update from a file, go back to the other one, restart. Only on OMG OS |
| This computer (`about`) | On OMG OS its name, and whether [others on the network find it](../../names/README.md) by that; the system, the processor, the memory, and since when it is on |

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

Wireless networks are another matter: a [service](../../wifi/README.md)
knows them and their passwords, and it takes orders from whoever sits at
the computer, without asking for a password of the system. The list is
the same as in the bar
([`wireless.omg`](../../desktop/wireless.omg)).

The same goes for the last two pages before "This computer". `omg-update`
and `omg-disk` do the work as root, with `--talk`, and check everything
again; the window only asks. What is in an update and who has signed it
is shown before anybody is asked for a password. The password for the disk
is another one than that of the user, and each change needs one that opens
the disk now. While an update is being installed the window asks before it
closes; stopping then does no harm.

What else belongs to the computer (its clock, its name, the firewall and SSH)
goes through one more such program, `omg-settings` ([`root.omg`](root.omg)). The
login service starts it the first time that something is changed, asks for the
password then, and it ends with the window. The window reads how things are from
files that everybody may read, and asks for a change in a line of JSON;
[`talk.omg`](talk.omg) has the list, which is short, and checks each one. It
can only do what is in that list. On a terminal there are commands for the same:
`service`, `date -s`, `hostname`, `namesd visible`, `firewall`.

- The firewall is off when its first rule is `in allow`; the others stay in the
  file behind it. The window sends the rules that it has seen with those that it
  wants, so that what somebody else has changed meanwhile is not lost.
- "Turned away lately" is about calls to a port where a program waits. The
  kernel does not remember those that nobody would have taken anyway.
- "Others can log in here" starts `sshd`, now and with the computer, and lets
  its port through the firewall. If the firewall cannot be changed, the service
  runs and nobody reaches it. `sshd` looks at its new settings before it is
  started again with them (`sshd -t`), and the old ones come back when it does
  not like them.
- Your keys are your own file, `~/.ssh/authorized_keys`, which the window writes
  itself, without a password.

`settings updates FILE` begins with that file. The file manager does
this for files whose names end in `.update`.

| File | |
| ---- | - |
| [`settings.omg`](settings.omg) | Opens the window |
| [`window.omg`](window.omg) | The pages, and what a change does |
| [`colors.omg`](colors.omg) | Squares of colour to choose from |
| [`../../desktop/sound/controls.omg`](../../desktop/sound/controls.omg) | The volumes, the same as in the bar |
| [`../../desktop/wireless.omg`](../../desktop/wireless.omg) | The list of wireless networks, the same as in the bar |
| [`network.omg`](network.omg) | Reads and writes the network's files, and knows which addresses can be right |
| [`touchpad.omg`](touchpad.omg) | The page about the touchpad |
| [`people.omg`](people.omg) | The page about people |
| [`disk.omg`](disk.omg) | The page about the passwords of the disk |
| [`updates.omg`](updates.omg) | The page about updates |
| [`settime.omg`](settime.omg), [`naming.omg`](naming.omg) | Who sets the clock, and what the computer is called: parts of the pages about date and time and this computer |
| [`firewall.omg`](firewall.omg), [`remote.omg`](remote.omg) | The pages about the firewall and SSH |
| [`asking.omg`](asking.omg) | How these four have something done as root |
| [`root.omg`](root.omg), [`talk.omg`](talk.omg) | `omg-settings`, which does it |
| [`computer.omg`](computer.omg) | What `/proc` and `/etc` say about the computer |

## Limits

- A rule of the firewall about calls from here to others, and one that ignores
  a call without an answer, can be seen and removed, but not made here: that is
  [`firewall`](../../unix/README.md)'s. The same goes for lists of groups and
  patterns in `sshd_config`: the page shows who may log in and changes nothing.
- When the service that others log in with does not run although it should, the
  page says so, and [Logs](../logs/README.md) why.
- Updates come from a file. Nothing looks for new ones, and there are no
  official ones yet.
- Programs that are open follow the theme and the scale if they are made
  with [`tools/ui`](../../ui/README.md). Others keep them until they are
  started again.
- Time zones come from the system's own list where it has one, and from
  a table in [`tools/lib/zones.omg`](../../lib/zones.omg) where not. The
  table knows how clocks go from now on, not how they went in the past.
- Linux and OMG OS only, like the desktop.

Tests: `tests/run.sh settings`, and `desktop-shell` for what the desktop
does with the file.
