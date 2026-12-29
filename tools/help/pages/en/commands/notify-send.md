# notify-send

Shows a message at the edge of the desktop.

    notify-send [-t MS] TITLE [TEXT]

It goes after six seconds, or after as many milliseconds as `-t` says. With
`-t 0` it stays until somebody closes it.

## Examples

    sleep 10m; notify-send Tea 'It is ready.'
