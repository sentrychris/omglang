# What is where

The folders of the system, the services that run, and where to read what
happened.

- `/home`: a folder for each person
- `/bin`: the programs of the system
- `/usr/share`: what they need: fonts, pictures, this help
- `/opt`: programs that people install
- `/etc`: the settings of the computer: its name, its people, its network
- `/var/log`: what the services wrote down
- `/media`: sticks and memory cards
- `/tmp`: for a moment; it is empty after each start
- `/proc`, `/dev`: not on the disk: what the system says of itself, and the devices

An [update](../commands/omg-update.md) replaces `/bin` and `/usr`. `/home`, `/etc`, `/opt` and `/var` stay.

## Services

A service is a program that works without a window, such as the one for the
sound. [service](../commands/service.md) lists them:

    service
    service log sound
    admin service restart sound

Each is a small file such as `/usr/lib/services/sound.toml`. Your own are in
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

The one in `/etc` counts before that in `/usr`, line by line.

## What happens

- [Logs](../programs/logs.md) shows what services and the kernel wrote, with a sign for
  mistakes
- [System monitor](../programs/monitor.md) shows what runs, and what it uses
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) and [dmesg](../commands/dmesg.md) do so in the
  terminal
