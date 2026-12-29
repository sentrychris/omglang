# 54. Passwords that programs keep are in one file that opens with the login

Accepted, December 2026.

## Context

A mail program needs a password for its server again and again, and so does a calendar. Until now
no program of OMG OS kept one: printers, scanners and folders of other computers ask each time. Nobody would
use a mail program that asks at every start, and people then choose short passwords or write them down.

## Decision

**One service for all programs of a user**, `omg-keys` ([`tools/keys`](../../tools/keys/README.md)). Programs ask it over a socket that only
this user can reach, with four words: is it open, get, put, drop.

**The file opens with the password that somebody logs in with.** The login service has it at that moment, and hands it over
through a pipe. Nobody has to remember another password, and without a password for the login nothing is kept.

**The password locks a random key, and the key locks the rest.** Argon2id makes trying passwords slow
(32 MiB for each try). A new password only locks the key anew.

**When the two passwords are not the same any more, nothing is lost by itself.** An administrator can give somebody a new
password, but cannot open the file. It is shut until the user says the old one or decides to forget what is in it.

**A program keeps a password only when the user has said so**, with a box to tick where the password is asked for.

## Why not something else

- **Each program its own encrypted file.** Then each asks for a password of its own, or has the key lying beside the
  file, which helps against nobody.
- **The interface of other desktops** (Secret Service, over D-Bus). We have no D-Bus, and of our programs none would gain by
  it.
- **Keeping the programs of one user apart.** They can all read the user's files, and could read the memory and the
  keys that are pressed. A question "may this program have this password?" would promise something that nobody can hold.
- **Keys in the computer's TPM.** It would help against trying passwords with a copy of the disk. There is no driver for one
  yet, and disks can be encrypted as a whole.

## Consequences

- The password of the login is in the memory of the login service for a moment longer, until it is handed over. The
  service leaves no core file.
- Whoever can run programs as this user while they are logged in gets every password. The README and the help
  say so.
- Programs have to work without it: on other systems it does not run.
