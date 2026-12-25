# net

Shows how this machine is connected, and changes the settings for that.

    net
    admin net dhcp
    admin net ADDRESS/BITS [ROUTER [NAME-SERVER]]
    admin net dns ADDRESS
    admin net ipv6 on|off

Without anything, or with `show`, it says how things are. A change counts within a
second and is there after a restart too.

- `dhcp`: the router gives this machine an address, as at the beginning
- `ADDRESS/BITS`: this address. `/24` means that the machines whose first three numbers
  are the same are reached without a router. Behind it the address of the router, and
  that of who knows the names of computers
- `dns ADDRESS`: only who is asked for names; `dns none` takes the one that the network
  says
- `ipv6 off`: does without addresses of the newer kind
- `--root DIR`: looks for all files in this folder, for trying out

## Examples

    admin net 192.168.1.20/24 192.168.1.1 9.9.9.9
    admin net dhcp

The same is on the page "Network" of the [settings](../programs/settings.md). It is in
the file `/etc/network`. See also [ip](ip.md) and [firewall](firewall.md).
