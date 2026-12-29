# scanners

Says which scanners there are, and which one is the usual one.

    scanners
    scanners show OFFICE
    scanners default OFFICE

Without a word it lists those that you know, and those that are found on this network
and on USB.
A star stands before the usual one.

- `show NAME`: what it can do
- `default NAME`: use this one when no other is named
- `add ADDRESS NAME`: one that is not found by itself, such as
  `scanners add 192.168.1.20 Office`
- `remove NAME`: not in the list any more
- `trust NAME`: this scanner has a new certificate, and that is right

Some scanners speak TLS and have signed their certificates themselves. The first one is
believed and written down in `~/.config/omg/certificates.toml`. If a scanner shows another one
later, nothing is sent to it until you say `trust`.

Your scanners are in `~/.config/omg/scanners.toml`, and those for everybody on this
computer in `/etc/scanners.toml`.

See also [scan](scan.md), and the [window](../programs/scan.md) that scans.
