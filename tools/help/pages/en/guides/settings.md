# Settings

Colours, size, keyboard, clock, sound, network and people are in one window,
which the launcher calls Settings.

What you change counts at once, and only for you. The network, the time, the firewall
and the list of people belong to the computer, so the program asks for your password there.

- **Everything is too small**: the page "Look" makes it larger, up to three times.
- **Hard to see, to hear or to press**: the page "Accessibility". See
  [Seeing, hearing and hands](access.md).
- **The wrong language**: the page "Language". The desktop changes at once, a program
  when it is started the next time.
- **Light or dark**, and a colour or a picture for the background: also "Look".
- **The wrong letters** appear: the page "Keyboard" has a list of 118 keyboards.
  See [Languages and keyboards](languages.md).
- **The clock is wrong by hours**: choose your place on the page "Date and time".
  When the time itself is wrong, "Set date and time…" on the same page sets it. With a
  network that is not needed: servers there say what time it is.
- **Another name for the computer**: the page "This computer". Others on the network find
  it by that name.
- **To work here from another computer**: the page "Remote login".
- **A program here is to be reached by others**: the page "Firewall". See
  [The network](network.md).
- **A keyboard, a mouse or headphones without a cable**: the page "Bluetooth" finds and connects
  them.
- **No network**: see [when something goes wrong](trouble.md).
- **The screen is locked** after ten minutes without a key, for people who have a
  password. "Look" is not the place for that yet: write `lock = 30` into the file
  below for half an hour, or `0` for never.

All of it is in the file `~/.config/omg/desktop.toml`, which you can change with
an editor as well. A second later the desktop has seen it.
