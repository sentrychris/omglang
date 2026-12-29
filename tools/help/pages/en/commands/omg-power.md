# omg-power

Tells how the battery, the cable and the lid are, and has the computer rest.

    omg-power
    omg-power processor
    admin omg-power sleep
    admin omg-power light 60
    admin omg-power compare

You can also choose "Sleep" beside "Switch off" in the launcher. If you have a
password, the screen locks before the computer rests.

While the computer rests, nothing runs, and it needs very little power. A key, the power
button or the lid wakes it up, and everything goes on as it was.

- `light PERCENT`: how bright the screen is, from 1 to 100. The keys for it and the sun in
  the bar of the desktop do the same. Not every screen can be changed; for one that can,
  `omg-power` says how bright it is
- `processor SECONDS`: how warm the processor is, how fast it runs, how much of the time it
  sleeps, and how many watts the battery gives. It looks for so many seconds, 5 without this
- `compare MINUTES`: does it help on this computer that its processor sleeps deeply? For that
  it is told to and not to, by turns. Take the cable out and leave the computer alone
  meanwhile. 8 minutes without this
- `--service`: look after the battery, the lid and the power button. The system starts that
  by itself: `service log power` shows what it has seen
- `--every SECONDS`: with `--service`, the time between two looks at the battery. 10
  without this

What the lid and the button do is in the file `/etc/power.toml`:

    lid = "sleep"
    button = "off"
    idle = "deep"
    speed = "auto"

`lid` can be `"sleep"` or `"nothing"`, and `button` can be `"off"`, `"sleep"` or `"nothing"`.
`idle` is how deeply the processor sleeps between two things that it has to do: `"deep"`,
`"light"` or `"hlt"`, hardly at all. Choose `"light"` if the computer stands still now and
then. `speed` is how the processor chooses its speed: `"auto"` is quicker with the cable in
than without, `"quick"` and `"saving"` are always the same, and `"fixed"` is always full speed.

After a change, `admin service restart power` reads the file again. Just before the battery
is empty, the computer is switched off.

See also [poweroff](poweroff.md).
