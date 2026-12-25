# People and passwords

Several people can use the computer, each with files, settings and programs of
their own.

The first one is made when the system starts for the first time. That person may
change the system. More are added on the page "People" of the
[settings](../programs/settings.md), where you also say who else may do that.

- Nobody can read the files of the others, unless they allow it: see
  [chmod](../commands/chmod.md).
- Your password is changed on the same page, or with [passwd](../commands/passwd.md).
- A computer with one person who has no password starts without a question.
- The logo key and `L` lock the screen. It locks by itself after ten minutes, if
  you have a password.

## For the whole system

Installing the system, services and the files of others need more rights than
you have in every day's work. Programs then ask for **your** password, and it
counts for this one time only. In the terminal the command [admin](../commands/admin.md) does
that:

    admin service restart sound

Type your password only when you have just asked for something that needs it.

## A forgotten password

Somebody who may change the system can give you a new one, on the page "People".
When there is nobody else, the files on the disk can only be reached from another
system: there is no way around the password from the login screen.
