# omg-wifi

Shows the wireless networks that are here, and joins one of them.

    omg-wifi
    omg-wifi join NAME [--hidden]
    omg-wifi leave
    omg-wifi known
    omg-wifi forget NAME
    omg-wifi on | off
    omg-wifi firmware FILE

Without anything it says how it is, and lists the networks with how strong they are. The
nearer to 0, the stronger: -45 dBm is very good, -80 dBm hardly enough.

- `join NAME`: into this network. It asks for the password, unless the computer knows it.
  From then on the computer joins it by itself, also after a restart
- `--hidden`: for a network that does not say its name and is not in the list
- `leave`: out of the network, and into none until you want that
- `known`: the networks that the computer joins by itself
- `forget NAME`: not this one any more; its password is forgotten too
- `off`: the radio stays off until somebody says `omg-wifi on`
- `firmware FILE`: keeps another file of its maker for an adapter, see below

Whoever sits at the computer may do all this, and root. With a cable in the computer,
the cable is used.

The same is in the bar of the desktop, and on the page "Network" of the
[settings](../programs/settings.md).

## Which adapters

Only those for USB with the chip MT7601U so far, and **nobody has tried one with a real
radio yet**: it was only tested with adapters that a program imitates. Wireless cards inside
a computer do not work.

This chip needs a file of its maker, `mt7601u.bin`. It comes with OMG OS, in
`/usr/lib/firmware`, and the licence of the maker lies beside it. When you have another
version that you would rather use, hand it in:

    omg-wifi firmware mt7601u.bin

[The network](../guides/network.md) has more about it. `admin service log wifi` shows what
happened, see [service](service.md).
