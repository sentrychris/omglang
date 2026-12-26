# omg-sticks

Opens, ejects, erases and encrypts USB sticks.

    admin omg-sticks
    admin omg-sticks WHAT [STICK]

Without anything it says which sticks there are and what is on them. The program
[USB sticks](../programs/sticks.md) does the same with a window.

- `open sdc1`: ask for the password of an encrypted stick and open it. Its files are in
  `/media` then. A stick that Windows has encrypted can only be read
- `password sdc1`: another password for an encrypted one. With `--only` it keeps the one that
  is typed, and no other one opens it any more
- `eject sdc`: write everything and let go of it, so that it can be pulled out
- `format sdc`: erase it and make it new, after a question
- `close`: eject every encrypted stick that is open

For `format` there are more:

- `--name NAME`: what the stick is called
- `--as KIND`: `fat32`, which every device reads, but with files of up to 4 GB, or `exfat`, for
  larger ones. Without this a stick above 32 GB gets exFAT
- `--encrypt`: nobody can read it without a password. Linux can open it too, Windows cannot

**Erasing does not remove the old files**, only what says where they are. Somebody with the right
tools can find them, unless the stick was encrypted before.

It never touches a disk that cannot be pulled out, nor the one that the system runs from.

## Examples

    admin omg-sticks
    admin omg-sticks format sdb --name PHOTOS
    admin omg-sticks format sdb --encrypt
    admin omg-sticks eject sdb
