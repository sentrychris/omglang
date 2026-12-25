# OMG Logs

Shows logs, and new lines as soon as they are written.

```sh
bin/omg --build tools/apps/logs/logs.omg omg-logs
./omg-logs                              # what is in /var/log
./omg-logs build.log                    # this file, and then those
./omg-logs --folder /tmp/try/var/log    # another folder
```

On OMG OS, `init` keeps
what every service prints in `/var/log/NAME.log`. On Linux it shows the
text files in `/var/log`. Those of systemd's journal are no text; write
the part that you want into a file first (`journalctl -b > boot.log`).

- **New lines** appear by themselves, once a second, while the last line
  is in sight. Scroll up to read and nothing moves any more. **Newest**
  (Ctrl+End) goes back to the end.
- **The search field** leaves only lines that have all of the words in
  it, and underlines them. Large and small letters are the same.
- **Warnings and errors** have a sign in front, and the list next to the
  search field can leave out all others. Programs do not agree on how to
  say that something is wrong, so this goes by words: "failed", "fatal",
  "err", "ValueError" and the like are errors, but "0 errors", "no
  error" and the name of a file such as `error.log` are not. All words
  are in [`tail.omg`](tail.omg).
- **A line** that is too long for the window is shown whole at the
  bottom when you choose it. Shift and Ctrl choose several, Ctrl+C copies
  them.
- When a log gets too large, `init` and logrotate give it the name
  `NAME.log.1` and begin a new one. The viewer shows both as one log and
  notices when it happens. Older ones, `.2` and so on, are logs of their
  own in the list, and packed ones are left out.

Of a large log only the last 4 MB are read. The line at the bottom says
so.

## Limits

- Times are shown as they are in the log. OMG does not know the time
  zone.
- Logs that belong to the administrator can only be read by them.
- Building it through C gives a program that cannot open a window yet.

## Files

| File | |
| ---- | - |
| [`logs.omg`](logs.omg) | the program |
| [`tail.omg`](tail.omg) | reads a log and what comes after, finds logs, says how bad a line is |
| [`pages.omg`](pages.omg) | the window |

Tests: `tests/run.sh monitor` ([`tests/monitor/`](../../../tests/monitor/README.md)).
