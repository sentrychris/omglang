# omg-wifi

Shows the wireless networks that are here, and joins one of them.

    omg-wifi
    omg-wifi join NAME [--hidden]
    omg-wifi leave
    omg-wifi known
    omg-wifi forget NAME
    omg-wifi on | off
    omg-wifi saving battery | always | never
    omg-wifi firmware FILE

Without anything it says how it is, and lists the networks with how strong they are. The
nearer to 0, the stronger: -45 dBm is very good, -80 dBm hardly enough. When it is in a
network it also says how fast it sends and hears in the air. About half of that gets through.

- `join NAME`: into this network. It asks for the password, unless the computer knows it.
  From then on the computer joins it by itself, also after a restart
- `--hidden`: for a network that does not say its name and is not in the list
- `leave`: out of the network, and into none until you want that
- `known`: the networks that the computer joins by itself
- `forget NAME`: not this one any more; its password is forgotten too
- `off`: the radio stays off until somebody says `omg-wifi on`
- `saving`: when the radio may sleep between two beacons of the access point, which saves
  power. Without a word from you it does while the computer runs on its `battery`. What others send
  to the computer then arrives up to a tenth of a second later. `never` is worth a try when
  the network only makes trouble without the cable of the computer. Only the cards inside
  computers can do it, and it was not tried with a real one yet
- `firmware FILE`: keeps another file of its maker for an adapter, see below

Whoever sits at the computer may do all this, and root. With a cable in the computer,
the cable is used.

The same is in the bar of the desktop, and on the page "Network" of the
[settings](../programs/settings.md).

## Which adapters

Inside the computer the Intel Wireless-AC 9461, 9462 and 9560 and the Wi-Fi 6 AX101, AX201 and
AX211, in notebooks with an Intel processor of the 10th to 14th generation, and the AX200 and
AX210 in any computer. On USB those with the chip MT7601U. **A real 9461 has joined two networks so far**, a phone's and a
building's. The others were only tested with ones that a program imitates.

Intel's cards use 802.11n and 802.11ac, with up to 433 Mbit/s in the air, or 867 for those with
two antennas (9560, AX200, AX201, AX210 and AX211). They do not use 802.11ax, which is Wi-Fi 6.
None of this was tried with a real card yet. If nothing gets through that way, the computer goes
back to the older rates by itself.

They need a file of their maker: `mt7601u.bin`, or one whose name begins with `iwlwifi-`. They come
with OMG OS, in `/usr/lib/firmware`, and the licences of the makers lie beside them. When you
have another version of `mt7601u.bin` that you would rather use, hand it in:

    omg-wifi firmware mt7601u.bin

[The network](../guides/network.md) has more about it. `admin service log wifi` shows what
happened, see [service](service.md).
