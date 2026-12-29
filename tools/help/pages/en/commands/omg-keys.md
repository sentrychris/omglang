# omg-keys

The passwords that programs keep for you, for a mail server for example.

    omg-keys [list]
    omg-keys open|close|password
    omg-keys get|drop NAME

A program such as [Mail](../programs/mail.md) keeps a password only when you have said so. All of them are
in the file `~/.local/share/omg/keys.json`, encrypted, and it opens when you log in with your
password. Without a password for logging in nothing is kept.

- `list`: says what is kept, without the passwords. That is also so with no word at all
- `open`: opens them where that did not happen at the login: over [ssh](ssh.md), or after somebody
  else has given you another password. It asks for the password that they have
- `close`: nobody gets one any more until they are opened again
- `get NAME`: prints one
- `drop NAME`: forgets one
- `password`: gives them another password. When you change the one that you log in with, that
  happens by itself

While you are logged in, every program that you run can ask for these passwords, as it can read
your files. The encryption is for the time when nobody is logged in, and for copies of the disk.

## Examples

    omg-keys
    omg-keys drop mail/9f31c2a7
