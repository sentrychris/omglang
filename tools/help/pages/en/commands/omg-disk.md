# omg-disk

The passwords of the encrypted disk that this computer runs from.

    admin omg-disk [OPTION]

Without an option it says which passwords there are. Each of them opens all of the
disk. For a change it asks for one that works first.

- `--change`: another password in place of one of them
- `--add`: one more, for somebody else
- `--recovery`: a long one that is drawn at random. Write it down, and keep it where
  nobody finds it together with the computer
- `--remove NUMBER`: this one does not count any more. The last one has to stay
- `--keyboard NAME`: the keyboard that they are typed on when the computer starts,
  such as `de`
- `--language CODE`: the language in which the computer asks for them then, such as `de`.
  It is that of the login screen, and changes with it by itself

**If all of them are forgotten, nobody can open the files again**, and nothing on the
computer can help. A disk is encrypted when the system is
[installed](omg-install.md); that cannot be changed later.

The password that you log in with is another one: [passwd](passwd.md) changes it.

## Examples

    admin omg-disk
    admin omg-disk --add
    admin omg-disk --remove 1
