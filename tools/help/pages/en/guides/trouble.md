# When something goes wrong

What to try, and where to look.

## A program does not answer

After five seconds its window turns pale, and a message asks whether to end it.
Its button in the bar has "End program" in the menu of the right button. The
[system monitor](../programs/monitor.md) can end everything that is yours, and so can
[kill](../commands/kill.md) in the terminal. What was not saved in it is lost; the text editor
keeps your text all the same.

## The desktop does not answer

`Ctrl+Alt+Backspace` ends it and all programs in it, and brings the login screen.

## The computer does not start after an update

Start it again: after a try that failed, the system from before the update comes back
by itself. To choose by hand, hold the space bar while the computer starts. If neither
of the two starts, [a stick repairs the disk](install.md).

## The disk is full

Empty the bin, and look with [Disk space](../programs/space.md) at what is large. As
long as nothing fits, programs cannot save.

## The disk is damaged

When something on a disk was damaged, a message says that it should be checked. "Check" in it opens a
terminal that asks for your password. If a file cannot be read, you can type the same yourself:

    admin fsck

It looks at everything on the disk while you go on working, and says what is wrong and what can
be done: see [fsck](../commands/fsck.md).

## Memory is used up

Programs and what they have open need memory. When little is left, a message says so
and names the program that has the most: close it, or some of what is open in it. When
there is none at all, the system ends the program that has the most, and a message says
which one it was. The [system monitor](../programs/monitor.md) shows how much each one has.

## No network

The page "Network" of the settings says what the computer knows. In the terminal:

    cat /proc/net/status

- `card none`: there is no card, or one that OMG OS does not know.
- `link down`: look at the cable.
- Wi-Fi: [omg-wifi](../commands/omg-wifi.md) says how it is, and what went wrong last.
- `state asking`: the router has not given out an address yet. Is it on?
- `state taken`: another computer has the address that was typed in by hand.
- A page by its name does not open, but others do: the server is away, not your
  network.
- Others cannot reach a program here: it needs a rule, see
  [The network](network.md).

## Something on Bluetooth does not connect

Hold its button for Bluetooth, or that for switching on, until a light blinks: only then can
others find it. Then push "Look for devices" on the page "Bluetooth" of the settings. The same
page says when the adapter of the computer does not work, and why. If the device has been with
another computer since, choose "Forget…" and connect it anew. The password of an encrypted disk is
asked for before Bluetooth is there: that takes the keyboard of the computer, or one with a cable.
Headphones that are with a phone often do not answer anybody else: end that there first.

## No sound

Is it muted? The bar has a sign with a loudspeaker, and in it a slider for each
program. If there is no sign, no sound card was found, or the service has ended:
`service log sound` says why, and `admin service restart sound` starts it again.

## Others do not hear me

Push "Try the microphone" on the page "Sound" of the settings, and speak: the bar beside it has to
move. If it hardly does, move the slider above it to the right. If there are several microphones,
choose the right one. Some headsets have a switch of their own. As long as a program is listening, a
red microphone is in the bar at the edge of the screen, and a click on it says which one.

## Wrong letters

Choose your keyboard on the page "Keyboard" of the settings. On keyboards with
two alphabets the sign in the bar says which one is on.

## A command says "Permission denied"

The file belongs to somebody else. `ls -l` says to whom. For the system's own
files there is [admin](../commands/admin.md).

## Somebody should look at it

These say most to somebody who knows the system:

    uname -a
    dmesg > kernel.txt
    service > services.txt

They can be sent as files. Read them before: the names of your files and
programs can be in them.
