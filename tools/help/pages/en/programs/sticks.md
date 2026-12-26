# USB sticks

Opens, ejects, erases and encrypts the USB sticks that are plugged in.

Choose one in the list and press one of the buttons below it:

- **Show files**: opens the stick in [Files](files.md)
- **Eject**: writes everything and says when the stick can be pulled out, or that a program
  still uses it
- **Open…**: for an encrypted stick, after its password. If Windows has encrypted it (BitLocker),
  its recovery key opens it too, and its files can only be read
- **Password…**: gives an encrypted stick another password
- **Erase…**: makes the stick new. **Everything on it is lost.** It asks for a name and for the format

The format is FAT32 or exFAT. Every device can read FAT32, but a file can have 4 GB at most.
exFAT takes files of any size, and old devices do not know it.

With "Encrypt it with a password" nobody can read the stick who does not know the password.
OMG OS and Linux can open it, Windows cannot. **If you forget the password, the files are
lost.**

Erasing does not remove the old files, only what says where they are. Somebody with the right
tools can find them, unless the stick was encrypted before.

In the terminal [omg-sticks](../commands/omg-sticks.md) does the same.
