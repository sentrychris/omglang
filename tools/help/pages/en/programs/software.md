# Software

Finds programs, installs them, brings new versions and removes them again.

Programs come from sources. A source is run by somebody: a friend, a school, a
project. OMG OS comes with none, so the first thing to do is to add one, with the
button "Add a source…". It wants a name of your choice and the address that you were
given.

An installed program can do everything that you can do, also read and delete your
files, and one that is installed for everybody can do that to each of them. Add only
sources of people you trust. When a source is added you see its key: compare it with one
that its owner told you in another way.

- Click on a program to read about it, and then on "Install"
- "Installed" on the left shows what you have. A number beside it says how many of them
  have a newer version, and "Update all" gets those
- "Remove…" takes a program away. What you made with it stays
- "Install for everybody…" is there for those who may change the system, and asks for the
  password. All who use the computer have the program then
- `Ctrl+F` goes to the search field
- `F5` looks for new programs and versions

A program is built on your computer from its source, which can take a minute. You can
close the window or stop it: then nothing has changed.

What you install with "Install" is only for you, in the folder `.local` of your home
folder. What is installed for everybody is in `/opt`, and only those who may change the
system can update or remove it. Both are in the launcher at once. In a terminal the
command [omg-pkg](../commands/omg-pkg.md) does the same.
