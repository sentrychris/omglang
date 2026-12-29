# Planned tasks

Reminders and commands at set times, once or again and again, and what became
of them.

```sh
bin/omg --build tools/apps/planned/planned.omg omg-planned
./omg-planned                           # with the service of this computer
OMG_CRON=DIR/run/cron/socket ./omg-planned      # or one that is only tried
```

The window is another way to the service [`crond`](../../cron/README.md), beside the
commands `crontab`, `at` and `batch`. It keeps nothing itself:

- What comes again and again is a line of the user's crontab. A comment above
  a line is the name of the task, and a line behind a `#` is one that is switched
  off, as people do it in an editor. Everything else in the table stays as it is:
  blank lines, variables, other comments.
- What is done once is a job of `at`. Its name is a comment in its first line.
- A reminder is the command `notify-send --wait --stay -- 'TEXT'`. It waits until its
  user is logged in, and stays on the desktop until it is closed.
- "Done lately" and "Last time" are read from `/var/log/cron/NAME.log`.

So whatever was made with the commands can be changed here, and the other way round. A
time that the dialog has no words for, such as `5 4 1-7 * 1`, is shown as it is, and can
be changed as it is ("As in a crontab").

The window looks every five seconds whether something is different. When somebody has
changed the table since then, the service refuses what the window wants to write (`was` in
[`crond.omg`](../../cron/crond.omg)), and the window does it again with the new table. What
takes the place of something else is there before that is taken away.

## Files

| File | |
| ---- | - |
| [`planned.omg`](planned.omg) | the start |
| [`window.omg`](window.omg) | the window |
| [`asking.omg`](asking.omg) | the dialog for one task |
| [`tasks.omg`](tasks.omg) | a crontab as a list of tasks, and changes to it |
| [`words.omg`](words.omg) | times in words |
| [`log.omg`](log.omg) | what became of the tasks |
| [`link.omg`](link.omg) | talking to the service without waiting for it |

## Limits

- A task has no desktop: it can show a message, but open no window.
- A reminder that waits for its user is gone when the computer is switched off.
- Variables of the table are not shown, and are changed with `crontab -e`.
- Of the log the last 512 KB are read.
- A job of `at` with several lines can get another time or name here, but not other
  lines.

Tests: `tests/run.sh planned`.
