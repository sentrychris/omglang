# mail

Reads and writes mails in the terminal, and in scripts.

    mail [OPTIONS] [NUMBER...]
    mail -s SUBJECT [OPTIONS] ADDRESS...

It works with the same mails as the window [Mail](../programs/mail.md), and with the accounts that were
set up there.

Without a number it lists the newest mails of the inbox, the newest last. `N` stands for one that is not
read, `*` for one with a star. The number in front of a mail shows it: `mail 1734`.

- `-f FOLDER`, `--folder=FOLDER`: in this folder, such as `Sent`
- `-n COUNT`, `--number=COUNT`: so many of them, and not 20
- `-u`, `--unread`: only those that are not read
- `-w WORDS`, `--words=WORDS`: only those in which all these words are, also in their texts and in the
  names of their files. It reads what is on this computer. Words between double quotes have to stand
  together: `mail -w '"tea party" bob'`
- `-F`, `--fetch`: looks for new ones first
- `-l`, `--folders`: the folders, each with how many are not read and how many there are
- `-A ACCOUNT`, `--account=ACCOUNT`: with this account, by its address. Otherwise it is the first one

With an address it writes a mail. Its text comes from the keyboard, up to `Ctrl+D`, or from another
command or a file.

- `-s SUBJECT`, `--subject=SUBJECT`: what it is about
- `-c ADDRESS`, `--copy=ADDRESS`: this one gets a copy
- `-b ADDRESS`, `--hidden=ADDRESS`: gets a copy, and the others do not see that
- `-a FILE`, `--attach=FILE`: with this file. It can be given several times
- `-S`, `--sign`: signed with your key
- `-E`, `--encrypt`: so that only those who get it can read it, and signed. This needs a key of your own
  and one of everybody who gets it. Otherwise it says what is missing and sends nothing
- `-P`, `--plain`: neither signed nor encrypted. Without these three it does what you have chosen with
  your keys in the window

The mail is put to those that wait and is sent in the background, also later when there is no
network. If the server refuses it, that is said in the window.

A mail that is signed or encrypted has a line "Security:" above its text, with what is known about
it. The keys are those of the window, where you also make one.

The password has to be in the keyring: check "Keep the password" in the window. Otherwise the command
asks for it, but only on a terminal. The same holds for the password of your key.

## Examples

    mail -F
    mail -s "The backup is done" ada@example.org < report.txt
    mail -s "Photos" -a cat.jpg -a dog.jpg "Bob Miller <bob@example.org>"
    df | mail -s "How full it is" ada@example.org
