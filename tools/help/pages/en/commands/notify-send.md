# notify-send

Shows a message at the edge of the desktop.

    notify-send [-t MS] [--stay] [--wait] TITLE [TEXT]

It goes after six seconds.

- `-t MS`: it goes after so many milliseconds. With `0` it stays until you close it
- `-s`, `--stay`: the same as `-t 0`
- `-w`, `--wait`: when you are not logged in, wait until you are

In a [crontab](crontab.md) and in jobs of [at](at.md) it finds your desktop by itself. The
window for that is [Planned tasks](../programs/planned.md).

## Examples

    sleep 10m; notify-send Tea 'It is ready.'
    echo "notify-send --wait --stay 'Water the plants'" | at 6pm
