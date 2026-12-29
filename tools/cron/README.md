# Things at set times

The service that does something later, or again and again, for everybody on
the computer: `/bin/crond`. People tell it what with the commands `crontab`,
`at` and `batch` ([`tools/unix`](../unix/README.md)). How they are used is in
the help: [Doing things at set times](../help/pages/en/guides/times.md),
[crontab](../help/pages/en/commands/crontab.md),
[at](../help/pages/en/commands/at.md). The window for all of it is
[Planned tasks](../apps/planned/README.md).

| | |
| --- | --- |
| [`crond.omg`](crond.omg) | the service: who asks, what is due, and when to wake up |
| [`table.omg`](table.omg) | reads a crontab, and says when a line comes next |
| [`moment.omg`](moment.omg) | reads the times of `at`: "4pm friday", "now + 20 minutes" |
| [`runs.omg`](runs.omg) | what is being done now, and the log |
| [`store.omg`](store.omg) | the files in `/var/spool/cron` |
| [`ask.omg`](ask.omg) | how the commands talk to the service; the window has [`link.omg`](../apps/planned/link.omg) |

## How it works

The service runs as root. The commands need no rights: they send one line of
JSON to the socket `/run/cron/socket`, which is open for everybody, and the
system says who is there. Nobody but root sees or changes what belongs to
somebody else. The files are in `/var/spool/cron`, where only root can look, as
a job of `at` has the whole environment of whoever gave it in it.

A task is a process group of its own, `/bin/sh -c COMMAND`, as its user and in
the groups of that user, without a terminal. The login service ends what somebody
has left running when they log out, but it leaves alone what has come from this
service (`/run/cron/pid`).

There is no mail on OMG OS. What a task writes, up to 64 KB of it, goes into
`/var/log/cron/NAME.log` once it has ended, with the time, how long it took and how
it ended. Only that user can read the file. At 256 KB it becomes `NAME.log.1`, and
a new one begins.

The service opens no file of a user. Their settings, which have their time zone, are read by a
process of theirs ([`theirs.omg`](../lib/theirs.omg)), so nobody can make it stand still.

`/etc/crontab` and the files in `/etc/cron.d` are tables of the system. Their
lines have the name of a user before the command, and they count only when nobody
but root can write to them. The service looks once a minute whether one of them
has changed.

## When a task comes late

The computer can be asleep or switched off, and somebody may set the clock.

- A line that comes round all the time, with `*` in its minute or its hour, is
  done when it would begin in this minute, and what was missed is left out.
- One with a time of its own is still done when it is not more than three hours
  late, and once. When the clock is put back by less than that, it is not done a
  second time.
- `@daily`, `@weekly`, `@monthly` and `@yearly` are always made up for, once, and
  after a start not before two minutes have passed. For that the service writes down
  when it has done them.
- A job of `at` waits until its time is over, however long that is.

In spring clocks leave out an hour. What has its time in it comes right after it. In
autumn an hour comes twice, and what has its time in it is done in the first one. The
times are those of the zone that the user has chosen in the settings, and otherwise
those of the machine.

`batch` begins one job a minute, and only when less than 0.8 tasks for each processor
want to work (`/proc/loadavg`).

## How it was compared

- `table.omg` with croniter, a library for Python: of 12,000 tables made by chance, half of
  them in UTC and half in six other zones, one did not have the same next times. It has a line
  for every eight hours, and its turn fell into an hour that is left out in Beirut: croniter
  does it later, and we leave it out, as Vixie's cron says. Around the days when clocks change 1,500
  tables did what Vixie's cron says it does, minute by minute.
- What is a table and what is not, with `crontab -n` of Debian. Ours is stricter: it
  refuses `10-5` and `1-5-7`, which that one accepts, and a line without a command.
- `moment.omg` with `at` 3.2.5: 5,000 times made by chance, in UTC and Berlin. 101 were
  not the same, and ours means to be different there. Sums that end in the past are
  refused, where `at` moves them on by a year; `midnight - 2 hours`, which `at` refuses, is
  ten in the evening. Sums that go over a change of the clock or over a leap year keep the
  time and the day, and a time in UTC is right when it is another day there.

## Differences

- `at 9` is refused, because it can be nine in the evening: write `9am` or `9:00`.
  Days that are not there, as `feb 30`, are refused, too; the other `at` takes the day
  after.
- `CRON_TZ` is refused in a table. `MAILTO` and `RANDOM_DELAY` are ordinary variables without
  an effect.
- Who may use it: everybody. There is no `/etc/cron.allow` and no `/etc/at.allow`.
- `~` for a minute by chance, `L`, `W` and `#` are not known.
- A program that calls `setsid` or puts itself into the background stays when its task has
  ended, but it is not in `atq` any more, and logging out ends it.

## Limits

1,000 jobs of `at` and 32 tasks at the same time for each user; 2,000 lines and
1 MB for a table; 100,000 letters for a job.

## Trying it

    omg --build tools/cron/crond.omg crond
    ./crond --root DIR --same-user &
    OMG_CRON=DIR/run/cron/socket omg tools/unix/crontab.omg -l

`DIR/etc/passwd` has to name you. `--clock FILE` gives it a clock that stands still
until the file changes, which is how `tests/run.sh cron` moves through weeks in a few
seconds. That tasks run as their user is tested on OMG OS: `tests/run.sh os-system`.
