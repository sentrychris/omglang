# 50. What strangers send over Wi-Fi is read by a program without rights

Accepted, December 2026. It goes on from [decision 37](0037-wifi-as-a-program.md), and uses what
[decision 45](0045-a-program-gives-up-its-rights.md) brought.

## Context

`omg-wifi` was one program and ran as root. It has to: it opens the adapter, makes a network
card and keeps the passwords. A card on PCI can reach all of the memory, so whoever has the
card has the computer. And the same program read every frame that anybody in reach sent, before
anybody had said who they are. It is ordinary OMG with checked memory, but the runtime has raw
mode in it, and a mistake in the logic needs no memory.

## Decision

**Two programs.** What takes frames of others apart is one of its own: looking for access points,
joining, the keys, the ciphers, the order of frames (`station.omg` and what it uses). It is
`omg-wifi --station`, which the service starts for each adapter. It runs as the user `wifi`, and after
opening its pipes it calls `process_confine()`. Then it can open, call and start nothing.

**The service keeps what is worth something**: the card and its driver, the files, all passwords
but one, and the socket for programs. It decides which network, from a list that the other one
gives it.

**The halves are not visible to the parts.** [`apart.omg`](../../tools/wifi/lib/apart.omg) has a stand-in for each
side: the keeper and the driver talk to something that looks like the station, and the station to
something that looks like a radio. All tests run with and without them, and have to say the same.

**What comes from the program without rights is not believed.** Each message is looked at before
anything is done with it: its form, that numbers are possible, that a channel is one that the radio has. One
that is wrong ends that program, and the service begins again. So does a program that goes on sending
when it was told that the radio is full.

**Frames for the computer do not go through the service.** The program without rights has the pipes
of the network card itself, or each frame would make two more ways.

## Why not something else

- **Moving the driver out as well**, and leaving a small root program. For a card on PCI that
  protects nothing: who writes its registers can have it write anywhere, as long as nobody uses
  the IOMMU.
- **The ciphers in the service**, so that keys are safer. Then each frame would be read by the
  program with the rights again.
- **One program that gives up its rights later.** It has to open an adapter again whenever one is
  plugged in, and write down networks.
- **Several adapters or networks in one such program.** One for each time that an adapter begins is
  simpler, and forgets everything when it ends.

## Consequences

- A mistake in what reads frames can do what the access point could do anyway: hear and change
  what is not encrypted by programs themselves. It has two things more. The password of the network that it
  is in; and it can claim that a network is here, and so get the password of that one,
  if it knows the name. The others it never sees.
- The service still looks at a little of what strangers send: the driver at the header of a frame, and
  that for Intel's cards at one element in the beacons of our access point.
- When the card does the cipher ([decision 37](0037-wifi-as-a-program.md)), the program without rights
  gives it the keys through the service, which only checks their form and that there is such a card. That
  tells the service nothing new: it has the password.
- Speed: on a server at 2.3 GHz, without a driver and with frames of 1,400 bytes, two programs open 308 to
  322 Mbit/s and one opened 232 to 242, because two processors share the work. Sending was 294 to 310 in place of 317 to
  322. On one processor they were 2 to 6 % slower. In OMG OS in QEMU a ping took about 1 ms longer (5 to 6 in place of 4 to 5), and
  as much as goes in both directions at once was the same or more. Not measured on a real computer.
- It takes about half a MiB of memory of its own.
- On Linux the user is not changed: there nobody but the owner can open a pipe by its name again. That
  is for trying it out; OMG OS is what it is made for.
