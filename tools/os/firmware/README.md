# What the computer starts

A computer with UEFI keeps a list of systems in its firmware, and tries them in an order. `omg-start` shows that list and changes the order. The [installer](../install/README.md) puts OMG OS on it, in front of the others.

```
$ admin omg-start
  0004  OMG OS: running; sda, partition 7; shows the others for 5 seconds
  0003  Windows Boot Manager: sda, partition 1
  0000  Setup
```

| | |
| --- | --- |
| `omg-start --next windows` | start that one the next time, and only then |
| `omg-start --first 0003` | put it in front of the others |
| `omg-start --wait 10` | how long OMG OS shows the others when it starts, up to 250 seconds; with 0 only when a key is held down |
| `omg-start --setup` | show the setup of the firmware the next time, where that is possible |
| `omg-start --add` | enter this OMG OS again, when another system has taken it off the list |
| `omg-start --remove 0004` | remove an OMG OS that is not there any more |

An entry is meant by its number, or by a part of its name that no other one has. Only root can do this, and only on a computer that was started from UEFI.

## The menu at the start

When there are other systems, the installer tells OMG OS to show them for five seconds. A number starts one. That does not go through OMG OS: the firmware is asked to start the other one once (`BootNext`) and the computer starts again. So the other system finds everything as it would be without OMG OS, which matters to Windows with BitLocker.

The desktop can do that too: "Restart into Windows Boot Manager" is where it is switched off, and so it is at the login screen.

A key that is held down while OMG OS starts shows the menu too, and then it waits.

## What keeps the others safe

- Entries of other systems are never written, and their order among each other stays as it is. An entry of an OMG OS whose partition is on no disk any more is removed when a new one is entered.
- An entry is read again after it was written. If the firmware has not kept it, that is said.
- The kernel ([`efi.omg`](../kernel/efi.omg)) lets root write to `BootOrder`, `BootNext`, `OsIndications` and `Boot0000` to `BootFFFF`, and to nothing else in the firmware. It has them as files in `/sys/firmware/efi/efivars`, as Linux does. Nobody but root can read them either, because everything else stands still while the firmware answers.
- The firmware's code runs with page tables of its own and can only reach its own memory and one page of ours. When it makes a mistake there, it is stopped, and the system goes on without it.

## The parts

| File | What it does |
| ---- | ------------ |
| `start.omg` | `omg-start`, for the computer it runs on |
| `command.omg` | What it does, for a computer that is described to it: so tests can describe one |
| `menu.omg` | The entries: read, made, and put in order. The [login service](../../login/README.md) uses it for the desktop |

`tests/fixtures/os/firmware-rules.omg` tests them without a firmware, and the part `beside` of `tests/os-boot.sh` with the one of QEMU. It has not been tried with the firmware of a real computer. Some of those are known to do things their own way: to forget entries, or to put them back in their old order.
