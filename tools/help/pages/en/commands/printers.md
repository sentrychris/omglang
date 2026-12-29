# printers

Says which printers there are, and which one is the usual one.

    printers
    printers show OFFICE
    printers default OFFICE

Without a word it lists those that you know, and those that are found on this network
and on USB.
A star stands before the usual one.

- `show NAME`: what it can do, what is wrong with it and how much ink there is
- `default NAME`: use this one when no other is named
- `add ADDRESS NAME`: one that is not found by itself, such as
  `printers add 192.168.1.20 Office`
- `remove NAME`: not in the list any more
- `set NAME size=A4`: what it does when nothing else is said. The others are
  `quality`, `sides`, `color`, `source` and `type`; `size=` takes it back
- `test NAME`: prints a page that shows whether all is well
- `identify NAME`: the printer blinks or makes a sound, if it can
- `trust NAME`: this printer has a new certificate, and that is right

A printer with an address that begins with `ipps://` speaks TLS. Its first certificate is
believed and written down in `~/.config/omg/certificates.toml`. If it shows another one later,
what you print waits until you say `trust`.

Your printers are in `~/.config/omg/printers.toml`, and those for everybody on this
computer in `/etc/printers.toml`.

See also [lp](lp.md), [lpstat](lpstat.md) and the [window](../programs/print.md) for all of this.
