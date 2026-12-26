# omg-power

Tells how the battery, the cable and the lid are, and has the computer rest.

    omg-power
    admin omg-power sleep

You can also choose "Sleep" beside "Switch off" in the launcher. If you have a
password, the screen locks before the computer rests.

While the computer rests, nothing runs, and it needs very little power. A key, the power
button or the lid wakes it up, and everything goes on as it was.

- `--service`: look after the battery, the lid and the power button. The system starts that
  by itself: `service log power` shows what it has seen
- `--every SECONDS`: with `--service`, the time between two looks at the battery. 10
  without this

What the lid and the button do is in the file `/etc/power.toml`:

    lid = "sleep"
    button = "off"

`lid` can be `"sleep"` or `"nothing"`, and `button` can be `"off"`, `"sleep"` or `"nothing"`.
After a change, `admin service restart power` reads the file again. Just before the battery
is empty, the computer is switched off.

See also [poweroff](poweroff.md).
