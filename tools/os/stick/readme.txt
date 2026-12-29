OMG OS, to try on a computer without installing it
==================================================

This stick starts OMG OS on a PC with UEFI (nearly all since 2012). The system
runs in the memory of the computer. It never writes to the computer's own disks,
to its clock or to the settings of its firmware: only to this stick.

It is a first try on real computers, and much of it has never been tried
there. It may well not start, or stop. Nothing is lost then: take the stick out
and switch the computer on again.


To start it
-----------

1. Shut the computer down, plug the stick directly into it (not into a hub, a
   screen or a dock; into a blue socket if there is one) and switch it on.
2. Press the key for the start menu again and again until it appears:

     Acer F12       ASRock F11     Asus Esc or F8     Dell F12
     Gigabyte F12   HP Esc or F9   Lenovo F12         MSI F11
     Samsung Esc, F10 or F12       Sony F11           Toshiba F12
     Surface: hold "volume down" and press the power button
     others: F8, F9, F10, F11, F12 or Esc

   If there is none, in Windows: hold Shift and choose Restart, then "Use a
   device".
3. Choose the entry with "UEFI" and the name of the stick.
4. If the computer refuses with a message about "Secure Boot", a "security
   violation" or "access denied", or simply starts Windows, "Secure Boot" has to
   be switched off in the settings of the firmware for the try, because OMG OS
   has no signature from Microsoft.
   BEFORE that: if Windows encrypts the disk (BitLocker or "device
   encryption"), it asks for the recovery key after such a change. Have it at
   hand (https://aka.ms/myrecoverykey), or suspend BitLocker for that long.
   Switch Secure Boot on again afterwards.

A small menu appears. Choice 1 starts OMG OS after 10 seconds.


If nothing happens
------------------

A screen that stays black, or stands still: take a photograph of what is on it,
and wait for 5 minutes. The computer should start again by itself. Start from the
stick once more then: what OMG OS said the last time is still in the memory, and
goes into the report. After that, choose 2 in the menu.


What to look at
---------------

The window "First try" goes through all of it: screen, keyboard, touchpad, sound,
network, USB, battery, programs, switching off. A mouse with a cable is good to
have: the touchpads of newer laptops have a driver, but only one real touchpad
has been tried with it.

Wi-Fi works with few cards, and only one real one has been tried so far: the
Intel Wireless-AC 9461, 9462 and 9560 in laptops with an 11th-generation Intel
processor. Without a mouse: press the logo key, type wi-fi, press Enter, go down
to Network, and from there with Tab to the list of networks.

Not supported yet: other Wi-Fi, Bluetooth, touch screens, cameras, fingerprints,
sound over HDMI, the graphics card's own speed, and disks that Intel's RST has
made one volume of. Single disks behind Intel's VMD have a driver, but nobody
has tried it on a real computer yet.


What is on this stick
---------------------

  EFI\BOOT\BOOTX64.EFI   starts the system
  OMGOS\SYSTEM.BIN       the system
  OMGOS\OPTIONS.TXT      words for the kernel, if somebody asks you for some
  REPORT\001\ ...        what was found, one folder for each try

A report has the names of the computer's parts, how large its disks are, what
the system said while it ran, the addresses that your network gave it, and what
you wrote into the window. It has no serial numbers, nothing from the computer's
disks and no passwords. They are text files: read them before you give them to
anybody.
