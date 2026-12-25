# Settings

Colours, size, keyboard, clock, sound, network and people are in one window,
which the launcher calls Settings.

What you change counts at once, and only for you. The network and the list of
people belong to the computer, so the program asks for your password there.

- **Everything is too small**: the page "Look" makes it larger, up to three times.
  Programs that are open have the new size when they are started again.
- **Light or dark**, and a colour or a picture for the background: also "Look".
- **The wrong letters** appear: the page "Keyboard" has a list of 39 keyboards.
- **The clock is wrong by hours**: choose your place on the page "Date and time".
  When the time itself is wrong, `admin date -s "2026-12-25 18:30"` in the terminal
  sets it.
- **No network**: see [when something goes wrong](trouble.md).
- **The screen is locked** after ten minutes without a key, for people who have a
  password. "Look" is not the place for that yet: write `lock = 30` into the file
  below for half an hour, or `0` for never.

All of it is in the file `~/.config/omg/desktop.toml`, which you can change with
an editor as well. A second later the desktop has seen it.
