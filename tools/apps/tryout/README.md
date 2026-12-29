# First try

A window for whoever starts OMG OS [from a stick](../../os/stick/README.md) on a computer that
nobody has tried yet. It goes through what there is to look at: screen, keyboard, touchpad and
mouse, sound, network, USB, battery and lid, programs, switching off. Each page says what to
do, has something to try it with, and asks how it went.

```sh
bin/omg tools/apps/tryout/tryout.omg
```

It is only part of the system on such a stick, where it opens after the login
([`tryout.desktop`](../../os/stick/tryout.desktop) in `/etc/xdg/autostart`).

- What somebody says is in `~/.first-try.json` half a second later, and from there
  `/bin/omg-report` puts it into the report on the stick, as `5-ANSWERS.TXT`. The window can be
  closed and opened again.
- Some pages also write down what they notice: which keys came, what the pointer did, whether
  the sound card took the tone, the network cards, USB devices and batteries.
- The window speaks the language of the desktop, and the report is English in all of them, but for
  what somebody writes: whoever reads it may not know the other one.
- `pages.omg` is all of it but the window, `tone.omg` the tone.

Suite: `tests/run.sh tryout`.
