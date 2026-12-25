# Finding computers by their names

`namesd` finds the addresses behind names, for all programs on a computer with
OMG OS, where it runs as a service from the start on. It asks the name servers,
as every system does. And it finds the computers on the same network that no
server knows, under names such as `printer.local`: with multicast DNS (RFC 6762),
which printers, phones, Macs and most Linux systems speak too. They find this
computer in the same way.

```sh
ping laptop.local             # any program finds it, nothing has to be set up
namesd status                 # what this computer is called on the network
namesd find www.example.com   # what is known about a name, or an address
namesd list                   # which services there are on this network
namesd list _ipp._tcp         # who has a printer
namesd visible no             # others do not find this computer by its name
service log names             # what it did
```

## The name of this computer

It is the one in `/etc/hostname`, up to the first dot, with `.local` after it. A
system that was never given a name is `bare.local`.
Before a computer takes a name it asks three times whether anybody has it. If
so it takes the next one: `omg.local`, `omg-2.local`, `omg-3.local`. When two
computers want one name at the same moment, both know by a rule which of them
gets it.

`namesd visible no` writes `visible = false` into `/etc/names.toml`. Then nobody
finds the computer by its name, and it still finds the others. In a network
that belongs to strangers, such as one in a café, that tells them a little less.

The [firewall](../os/README.md#network) of a new system lets in what this needs
(`in allow udp 5353 from network`). With rules of your own in `/etc/firewall`
that line has to be there, or others cannot ask for the name. To find them it is
not needed.

## Who is asked

| A name | |
| ------ | - |
| `localhost`, this computer's own, those in `/etc/hosts` | `namesd` knows them itself |
| `NAME.local`, services such as `_ipp._tcp.local`, addresses that begin with 169.254. or fe80: | All computers on this network. After four seconds without an answer there is no such name |
| ends in `.invalid` or `.onion` | Nobody: such names are not for name servers |
| all others, `mail.office.local` too | The name servers that the network or `/etc/network` names, one after the other |

- **Name servers.** The one that has answered last is asked first. When it says
  nothing for a second, the next one is asked too. What comes counts only if it
  is from that server, for this question, with a number and to a port that
  nobody could guess. Answers that are too long for a packet are asked for again
  over TCP.
- **It remembers** up to 2,000 answers, for as long as the server says that they
  are good, also that there is no such name. On another network it forgets them.
- **Names on this network** are remembered as well, up to 1,000. Programs are
  told to ask again after ten seconds, because computers come and go.
- **What it does not believe:** an answer from a computer that is not on this
  network, and one that leads a program back to its own computer.

Nothing of this is signed. Who sits on the same network can claim to be
`printer.local`, and a name server can say what it likes. A program that has to
be sure who is at the other end needs TLS. The service hands on what a server says
about DNSSEC, but does not check it.

## How programs come to it

It listens at port 53 of 127.0.0.53, as packets and over TCP, and answers like any
name server. While it does, the kernel names that address in `/etc/resolv.conf`,
which all programs read, and asks there itself. Without the service both go to
the name servers of the network again. A disk that has a file
`/etc/resolv.conf` of its own is left as it is.

Only root may open that port. But what reads messages from strangers should have
no rights, so there are two processes: one, as root, that carries questions and
answers and does not look into them, and one, as the user `names`, that does the
work.

| File | |
| ---- | - |
| [`namesd.omg`](namesd.omg) | The program, and the commands for people |
| [`front.omg`](front.omg) | The process that has the port |
| [`service.omg`](service.omg) | Who knows a name, and what a program is told |
| [`near.omg`](near.omg) | Multicast DNS: this computer's name, and those of others |
| [`servers.omg`](servers.omg) | Name servers, and what they have said |
| [`message.omg`](message.omg) | Messages as they are in packets |
| [`address.omg`](../lib/address.omg) | Addresses as text and as bytes |
| [`real.omg`](real.omg) | The sockets and files of this computer |

`service.omg` and what is below it touch no socket and no clock. The tests give
them a network of their own ([`tests/names/`](../../tests/names/)), where a minute
is over in a moment.

## What is tested

With other systems: with Avahi 0.8 on a cable both ways, also when both want the
same name, and as the server of `dig` and of the C library of Ubuntu. IPv6 only
between two machines with OMG OS, in QEMU. Never with a real printer, phone or
Mac.

## What is not there

- Services of this computer are not announced, such as a web server. Others only
  find its name.
- One network at a time, as in all of OMG OS.
- DNS over TLS or HTTPS, checking DNSSEC, search lists for short names, and the
  names of Windows before version 10 (NetBIOS, LLMNR).
