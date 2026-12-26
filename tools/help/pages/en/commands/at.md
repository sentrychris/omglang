# at, atq, atrm, batch

`at` does commands once, at a time that you say, and `batch` as soon as the
computer has little else to do.

    at [-v] [-q QUEUE] [-f FILE] TIME
    batch [-q QUEUE] [-f FILE]
    atq [-q QUEUE] [NUMBER]...
    atrm NUMBER...

The commands come from standard input: type them and end with `Ctrl+D`. They begin
in the folder where you are now, with the variables that you have now, also when you
are not logged in any more.

`atq` lists what is waiting, each with a number, and `atrm` takes jobs away.

- `-f FILE`: the commands are in this file
- `-t TIME`: a time as `202612311830`, for programs
- `-q QUEUE`: a letter. Capital ones wait until there is little to do, as in `batch`,
  whose own letter is `b`
- `-v`: say first which time that is
- `-c NUMBER`: show what a job does
- `-l`, `-r`, `-d`: the same as `atq` and `atrm`

## Times

    at now + 20 minutes
    at 17:30
    at 9am tomorrow
    at noon friday
    at 8:15 24 dec
    at midnight + 3 days
    at 1800 2026-12-31

- `now`, `noon`, `midnight`, `teatime` (four o'clock), `9am`, `17:30`, `1730`; with
  `utc` behind it a time in UTC
- `today`, `tomorrow`, `friday`, `next week`, `jan 5`, `5 jan 2027`, `2027-01-05`,
  `05.01.2027`, `01/05/2027` (the month first)
- `+` or `-`, a number, and `minutes`, `hours`, `days`, `weeks`, `months` or `years`

A time that is over for today means tomorrow.

## What comes out

It comes into the file `/var/log/cron/NAME.log`, with the time, how long it took and
how it ended:

    echo "sh backup.sh" | at 4pm friday
    atq
    tail /var/log/cron/ada.log

For what comes again and again there is [crontab](crontab.md). See also
[Doing things at set times](../guides/times.md).
