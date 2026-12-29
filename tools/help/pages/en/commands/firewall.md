# firewall

Shows and changes who may call this machine.

    firewall
    admin firewall allow WHAT PORT from WHOM
    admin firewall remove NUMBER...
    firewall check [FILE]

Without anything behind it, it lists the rules, how often each has counted, and who
was turned away. The first rule that fits counts. A new one comes in front of the
others.

- `allow`, `refuse`, `ignore`: let them in, answer as if nobody were there, or say
  nothing at all
- `out`: in front of these: about calls from here to others
- `tcp`, `udp`, `ping`, `any`: what it is about. Behind `tcp` and `udp` can be a port,
  or several: `5000-5010`
- `from WHOM`, `to WHOM`: an address, many of them (`192.168.1.0/24`), or `network`,
  all machines that are reached without a router. Without it, everybody
- `remove NUMBER`: takes a rule away, by its number in the list
- `check`: does each line of `/etc/firewall` make sense?
- `--root DIR`: looks for all files in this folder, for trying out

## Examples

Other computers in the house may reach a program that waits at port 8000:

    admin firewall allow tcp 8000 from network

The rules are in `/etc/firewall`. While there is no such file, those in
`/usr/lib/firewall` count: nobody gets in, but a ping from the same network is
answered. The page "Firewall" of the [settings](../programs/settings.md) shows and changes them
too. See also [The network](../guides/network.md).
