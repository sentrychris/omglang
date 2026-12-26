# namesd

Finds the addresses behind names, and the computers on the same network.

    namesd status
    namesd find NAME-OR-ADDRESS
    namesd list [SERVICE]
    namesd visible yes | no

It runs as a service from the start on, and all programs ask it. This is the way to ask
it yourself.

- `status`: what this computer is called on the network, and which name servers it asks
- `find NAME`: the addresses of a name, or the name of an address
- `list`: which services there are on this network; `list _ipp._tcp` who has a printer
- `visible no`: other computers do not find this one by its name; for root, see [admin](admin.md)

A name that ends in `.local`, such as `laptop.local`, belongs to a computer on the same
network. This one has its name from `/etc/hostname`.

`service log names` shows what it did, see [service](service.md).
