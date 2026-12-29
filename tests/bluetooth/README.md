# Adapters and devices that do not exist

`tests/run.sh bluetooth` tries [`tools/bluetooth`](../../tools/bluetooth/README.md) without any radio, and
the section "a keyboard and a mouse on Bluetooth" of `tests/os-net.sh` a whole machine with it. **No
real adapter, keyboard or mouse has been tried** (2026-12-29).

| File | What it is |
| --- | --- |
| [`air.omg`](air.omg) | adapters as a computer sees them, and what is between two of them. They have moods: silent, slow, old, easily confused |
| [`things.omg`](things.omg) | keyboards and mice, classic and LE, and what they can do wrong |
| [`devices.omg`](devices.omg) | 35 situations as a story, with a clock of their own; `devices.expected` is how it goes |
| [`hostile.omg`](hostile.omg) | what arrives is damaged now and then, or nobody has asked for it. When that is over a new keyboard has to work, and a program without rights that says anything ("wolf") has to be found out. `hostile SEED SECONDS` |
| [`taken.omg`](taken.omg) | what the service does not take from the program without rights, when somebody has taken that over |
| [`secrets_test.omg`](secrets_test.omg), `secrets.txt` | the computations against 21 results of Bumble. 280 others were the same, once |
| [`chip.omg`](chip.omg) | Intel's chip: it wants its program, and compares every byte with the file |
| [`talking.omg`](talking.omg), [`serving.omg`](serving.omg) | in place of `omg-usb-talk`, and the service with all that around it. `service.expected`, `two.expected` and `moods.expected` are what the command says |
| [`room.omg`](room.omg) | a room with an adapter and devices in it, told by files what to do. [`usb_bluetooth.omg`](../fixtures/os/usb_bluetooth.omg) plugs it into QEMU (`usb-redir`) |
| [`bench.omg`](bench.omg), [`serve.omg`](serve.omg), [`bumble_keys.py`](bumble_keys.py) | for trying it against Bumble, see below |

After a change that is meant, write the story again and read what is different:

```sh
bin/omg tests/bluetooth/devices.omg > tests/bluetooth/devices.expected
```

## Against Bumble

Both ends of the tests above were written by the same hands, and agree also where both are wrong. So the
computer's side was tried against [Bumble](https://github.com/google/bumble) 0.0.236, Google's Bluetooth stack in Python,
as a keyboard with a mouse in it. This is not part of the suite, because it needs Python packages.

```sh
python3 -m venv /tmp/bumble && /tmp/bumble/bin/pip install bumble==0.0.236

# Bluetooth LE, with an adapter that Bumble imitates as well
/tmp/bumble/bin/python3 tests/bluetooth/bumble_keys.py le 7400 type      # and in another terminal
bin/omg tests/bluetooth/bench.omg 7400 /tmp/known "Bumble keys"

# a classic one. Bumble's imitated adapters cannot pair those, so both are on ours
bin/omg tests/bluetooth/serve.omg 7500 00:11:22:33:44:55 - 7501 66:77:88:99:AA:BB -
/tmp/bumble/bin/python3 tests/bluetooth/bumble_keys.py classic 7501 type
bin/omg tests/bluetooth/bench.omg 7500 /tmp/known2 "Bumble classic"
```

`type` is a keyboard on which the number has to be typed: into the terminal of `bumble_keys.py`. The other words are at
its top. Tried on 29 December 2026, each with the right and the wrong number or answer: LE with nothing to show, with `type`,
`show`, `yesno`, the same with `legacy` for the first two, an address that changes (`private`), and coming back with the key;
classic with nothing to show, `type`, `yesno`, `type,old`, and calling the computer (`calls`), also to be forgotten (`plug`). The last
one has shown that both sides asked at the same moment who the other one is.
