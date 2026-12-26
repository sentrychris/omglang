# USB sticks

A window with the USB sticks that are plugged in. It is in the list of
programs on OMG OS and makes sense nowhere else.

- **Show files** opens the file manager. **Eject** writes everything and
  says when the stick can be pulled out, or that a program still uses it.
- **Open…** asks for the password of an encrypted stick, or for the recovery
  key if Windows has encrypted it. The desktop also
  offers that when one is plugged in, and then only the question appears
  and the files after it.
- **Password…** asks for the password that an encrypted stick has and for
  another one, which takes some seconds. When more passwords open it, it
  offers to forget those.
- **Erase…** shows what will be lost, and asks for a name, for FAT32 or
  exFAT, and whether the stick shall be encrypted. FAT32 is chosen already
  for a stick up to 32 GB, and exFAT for a larger one. Enter does not push that button. While it
  writes, the window cannot be closed.

The window runs as whoever is logged in and touches no stick itself.
[`omg-sticks`](../../os/sticks/README.md) does that as root, and checks
everything again. It needs no password:
[decision 23](../../../docs/adr/0023-usb-sticks.md) says why.

| File | What it is |
| ---- | ---------- |
| `sticks.omg` | The program: `sticks`, or `sticks sda1` for one password |
| `window.omg` | What is in the window |
| `key.omg` | The question for a password or a recovery key, for the file manager as well |
| `helper.omg` | Requests to `omg-sticks`, and its answers |
| `eject.omg` | "Eject" for other programs, such as the file manager |

Tests: `tests/run.sh sticks`. A user goes through the window without a
screen, with the real program behind it and sticks that are only in
memory. `tests/run.sh os-sticks` uses it in QEMU.
