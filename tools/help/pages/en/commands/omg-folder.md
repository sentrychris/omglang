# omg-folder

Shows folders of other computers, cameras and phones as if they were on this one.

    omg-folder open ADDRESS
    omg-folder close [-f] ADDRESS | DIRECTORY
    omg-folder list
    omg-folder find
    omg-folder shares ADDRESS

A folder that is open is in a directory below `/net`, and all programs can work with what is
in it. There are three kinds of addresses:

    sftp://ada@nas/srv/music
    smb://ada@nas/photos
    usb://1-6

`sftp://` is for computers with SSH, and `ada@nas:/srv/music` means the same. `smb://` is for
Windows, Samba, and most boxes with disks for the network (NAS). `usb://` is a camera or a
phone that is plugged in; `find` says the address. Unlock a phone, and choose there that the
cable is for transferring files.

- `open ADDRESS`: asks for your password there, and says in which directory the folder is
- `close ADDRESS`: ends it, by the address or the directory; `-f` also when a program
  still uses it or the computer is gone. What was not written yet is lost then
- `list`: which folders are open
- `find`: which computers on this network say that they have folders for others, and which
  cameras and phones are plugged in
- `shares smb://COMPUTER`: which folders a computer shares
- `--window [ADDRESS]`: all of it in a window, see [Network folders](../programs/network.md)

Your password is kept in the memory of the program for as long as the folder is open,
and nowhere else. When you log out, all folders are closed. Others who use this computer
cannot look into them.

When the other computer does not answer, programs get an error after some seconds, and
the folder works again as soon as it is back.

A camera or a phone that is pulled out has no folder any more. Close it before that, if you
have copied something to it.

## What is different there

- On a folder with `smb://` files have no rights of their own, and no second names
- Such a folder cannot be renamed while a file in it is open
- Names with more than 255 bytes, such as 86 Chinese characters, are too long for a directory here. They are
  cut, and end with `~`, a number and their ending. Over there they stay as they are
- Files on a camera or a phone have no rights and links, and nobody can set their times

## Example

    omg-folder open ada@kitchen:photos
    cp /net/kitchen-photos/cat.jpg .
    omg-folder close /net/kitchen-photos
