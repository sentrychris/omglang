# Installing

How OMG OS comes from a stick or an image onto a disk of the computer.

**Everything on that disk is lost.** The system takes a whole disk; it cannot
share one with another system yet. It has been tried in virtual machines only and
never on a real computer: use one whose disk may be lost.

1. Start the computer from the stick or the image.
2. Open "Install OMG OS" in the launcher, or type `admin omg-install` in the
   terminal.
3. Choose the disk. Those that cannot be used say why.
4. Give the computer a name, and say where it is.
5. The last question shows once more which disk it is, and wants the words
   `erase` and the name of the disk. Nothing is written before that.

It then writes, reads everything back and compares. Take the stick out and start
again. The new system asks who uses it.

At least 110 MB more than the system itself have to be on the disk. Computers
with a BIOS and with UEFI can start it, but not while Secure Boot is on: that is
switched off in the setup of the computer.

[omg-install](../commands/omg-install.md) has what it can do in the terminal.
