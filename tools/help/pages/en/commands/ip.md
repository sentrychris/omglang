# ip

Shows the network cards, the addresses of this machine, and which way packets take.

    ip [OPTIONS] address|link|route|neighbour|maddress [CARD]
    ip route get ADDRESS

It only shows. [net](net.md) changes the settings. The first letters are enough: `ip a`.

- `address`: each card with its addresses
- `link`: each card, without the addresses
- `route`: who gets packets for which network; `default` is the router, for all the
  rest
- `route get ADDRESS`: which way a packet to this address would go
- `neighbour`: the machines of this network that were spoken with, and the numbers of
  their cards
- `maddress`: the groups that this machine listens to
- `-4`, `-6`: only that kind of address; `-f inet`, `-family inet6` say the same. Without
  one, `route` is about the first kind
- `-br`: short, a line for each card
- `-o`: everything about a card on one line
- `-s`: also how much came and went

## Examples

    ip -br addr
    ip -6 route
    ip route get 9.9.9.9

See also [ss](ss.md) for who is connected, and [The network](../guides/network.md).
