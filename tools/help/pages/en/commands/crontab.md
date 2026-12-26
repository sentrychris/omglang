# crontab

Your table of commands that the computer does by itself at set times.

    crontab -e
    crontab [-u USER] -l | -r [-i] | --next
    crontab [-u USER] FILE | -
    crontab -T FILE

- `-e`: change the table, with the editor that `VISUAL` or `EDITOR` names, or
  else with [nano](nano.md)
- `-l`: show it
- `--next`: when each command begins next
- `-r`: take the whole table away; with `-i` it asks first
- `-T`: only look whether a file is a table without mistakes; also `-n`
- `-u USER`: the table of somebody else, for administrators

With the name of a file, that file is your table from now on, in place of the one
before. `-` reads it from standard input.

## The table

Each line has five fields and a command:

    # minute  hour  day  month  weekday   command
      30      9     *    *      mon-fri   sh ~/bin/report.sh
      */10    *     *    *      *         date >> ~/times
      0       12    1    jan,jul  *       echo "half a year" >> ~/notes

- `*`: always
- `1,15`: this one and that one
- `9-17`: from here to there
- `*/10`: every tenth, `9-17/2` every second one of them
- `mon`, `jan`: days and months have names; Sunday is also 0 and 7

When a line has a day and a weekday, one of the two is enough: `0 9 13 * fri`
means every Friday and every 13th.

These words take the place of the five fields:

- `@hourly`, `@daily`, `@weekly`, `@monthly`, `@yearly`: at the beginning of each.
  When the computer was off at that time, all but the first are done soon after the
  next start
- `@reboot`: each time the computer has started

A line such as `NAME=value` sets a variable for the commands below it. In a command
`%` begins a new line, and what comes after the first one is what the command
reads; write `\%` for the sign itself.

## What comes out

There is no window and no terminal. What a command writes comes into the file
`/var/log/cron/NAME.log`, with the time, how long it took and how it ended:

    tail /var/log/cron/ada.log

It begins in your home folder, also when you are not logged in, and goes on when you
log out. For something that is done once there is [at](at.md). See also
[Doing things at set times](../guides/times.md).
