# 68. Bluetooth is two programs, and the one that listens to strangers does not keep a key

Accepted, December 2026. It goes on from [decision 37](0037-wifi-as-a-program.md) and
[decision 50](0050-what-strangers-send-has-no-rights.md), which did the same for Wi-Fi.

## Context

The first laptop with OMG OS had one part without a driver: Bluetooth, in Intel's card for wireless
networks. An adapter does little by itself. The computer looks around, pairs, keeps the keys, and
speaks five protocols before a key on a keyboard is a key. All of these take apart what anybody
within ten metres sends, before anybody has said who they are. Other systems had their worst faults
in just that, and in the kernel (BlueBorne in 2017, BleedingTooth in 2020).

What is worth something here is small: the keys of the devices, and the way to the keyboard. Whoever
has a key can be that keyboard, or read what is typed on it.

## Decision

**Nothing of Bluetooth is in the kernel** but two things that serve others as well: root can write keys
to `/dev/input/event0`, as it could write movements to `event1` already, and whoever has that open
hears of the light of Caps Lock.

**Two programs.** `omg-bluetooth --worker` has all the protocols (`lib/host.omg` and what belongs to it). It runs as
the user `bluetooth` and calls `process_confine()`, so that it has two pipes and nothing else. The service has the adapter,
the files, the socket for programs and the two files for keys and movements.

**The worker has no keys.** Each device that the computer knows has a number that is made up anew each time
the worker begins, and stands where the key would be. When the worker tells the adapter to use "that key", the service
puts the real one in. A new key of classic Bluetooth comes from the
adapter and stays in the service. With Bluetooth LE the computer works it out itself: the worker does that while a
person pairs, hands it over, and gets such a number in its place.

**The service passes on only orders that it knows**, each as long as it has to be. Adapters have orders that write
into their own memory, and a chip on USB is a computer of its own.

**A person pairs.** The worker says "this one is to be remembered", and that counts only while somebody
has asked for a device, and once. It cannot be the end of another one: a new device that says it has the address of
one that is known has to have its name or its secret too. Nothing is paired because the other side wants it, also not without a number ("Just
Works").

**Whoever sits at the computer decides**, without a password of the system, as with Wi-Fi.

**Headphones are a sound card without a device.** The sound server asks the service for them on its socket and sends the sound
there; the worker makes it small and sends it on time. Only the user `sound` and root may do that. The worker says how late
the headphones are, and the sound server counts it in, so that programs which play films need to know nothing of Bluetooth.
Their volume is that of the card. SBC is the only codec, because all headphones have to know it.

## Why not something else

- **In the kernel**, as Linux has the lower half. It is fast enough without: a keyboard says something 100 times
  a second at most, and sound over Bluetooth is 40 kB a second.
- **One program for each device.** The adapter is one, and most of what goes wrong does so before it is
  clear which device is speaking.
- **The coding of the sound in the sound server.** Then sound would go from there to the worker in packets that the service
  cannot check, and the sound server would have to know how fast the radio is. The worker knows it, and takes fewer bits for a while.
- **The keys in the worker**, and only the file in the service. It would be simpler by a table. But then a fault
  in one of the five protocols gives away all keyboards, also those that are not there, and for good.
- **A list of what a keyboard may type.** Nobody can tell a stranger's typing from that of the owner.

## Consequences

- Somebody who takes the worker over can type, move the mouse, hear what is played on headphones and tell lies about devices,
  until it ends. They cannot
  get at files, the network, or the keys of devices that were paired before. In the moment when a person pairs
  they can be what is paired.
- What is new between the two needs a check of its form in `lib/apart.omg`, and a new order for the adapter a line
  in the table there.
- A device that is paired without a number can have somebody in between, if that somebody is there at this moment.
  For keyboards, where there is something to read, the command and the settings say so when it is paired, and the list says it
  from then on (`sure`). A device that had a number is not taken without one in its place, unless a person has forgotten it.
- A classic device that calls is asked whether it has the key, also when it has switched the encryption on already. Whether it uses the
  newer cipher (AES-CCM) after it was paired with the newer keys is not looked at.
- Keyboards on Bluetooth do nothing before the services run: not in the firmware, not in the boot menu, not
  for the password of an encrypted disk.
- On 29 December 2026 all of this has only met Google's Bumble, and adapters and devices that programs imitate.
