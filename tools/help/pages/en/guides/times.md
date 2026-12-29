# Doing things at set times

The computer can do something for you at a time that you choose, once or again and
again, also when you are not logged in. It has to be on for that.

The program [Planned tasks](../programs/planned.md) does it with a window: reminders,
commands, and what became of them. The rest of this page is about the same in a terminal.

## Once

[at](../commands/at.md) takes commands and does them later. Type this in a
[terminal](terminal.md), and end the list of commands with `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` shows what is waiting, and `atrm` takes it away again.

## Again and again

[crontab](../commands/crontab.md) keeps a table with a line for each task. This opens
it in an editor:

    crontab -e

A line begins with minute, hour, day, month and weekday, and `*` means "always". The
command follows:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

The first one is done on weekdays at half past nine, and only when the computer is on
then or not more than three hours later. The second one is done once a day, and it is
made up for when the computer was off.

`crontab --next` says when each of them begins next, so you can see whether a line means
what you want.

## What became of it

Nothing appears on the screen, unless a command is `notify-send --wait --stay TEXT`: that
is a reminder. What the commands write is in a file with your name:

    less /var/log/cron/ada.log

If something works in the terminal and not at its time, it may be a program that is not
in `/bin`, `/usr/bin`, `/opt/bin` or `~/.local/bin`: write its whole path in the table.

## When clocks change

Times are those of the clock on your desktop. A task at half past two comes at three
o'clock in the night in which that hour is left out, and only once in the night in which
it comes twice.
