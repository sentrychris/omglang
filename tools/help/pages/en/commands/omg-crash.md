# omg-crash

Shows what the system wrote down when it stopped with a fault, and when a
program was ended by one.

    omg-crash
    omg-crash show [NUMBER]

Without a word after it, it lists the reports, the latest first. `show` prints
one of them, the latest without a number.

- `remove NUMBER`, `remove all`: takes reports away. That needs `admin`
- `read FILE`: says what is in a core file, which programs can leave behind
- `--root DIRECTORY`: before all of these, for the files of another system
- `--service`: collects the reports. The system starts that by itself

The report of a program can only be read by its user. It has the places in the
program where it stood, and nothing of what the user had written.

After a fault of the system the computer starts again after 30 seconds. The
file `/etc/crash.toml` can change that:

    restart = 30
    keep = 20
    programs = 50

`restart = 0` leaves the message on the screen until somebody comes. `keep` is
how many reports of the system there are at most, `programs` how many of
programs; with `programs = 0` none are made.

See also [dmesg](dmesg.md).
