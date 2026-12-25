# timeout

Runs a command, and ends it when it takes too long.

    timeout [OPTIONS] TIME COMMAND [ARGUMENT]...

The time is one of [sleep](sleep.md). When it is over, the command and all that
it has started get a signal, and `timeout` ends with 124.

- `-s SIGNAL`: this one, instead of TERM; see [kill](kill.md)
- `-k TIME`: when it is still there so much later, KILL
- `-p`: ends with the status of the command, not with 124
- `-f`: the command can use the terminal, and what it has started is left alone
- `-v`: says when it sends a signal

## Examples

    timeout 10 wget.sh
    timeout -k 5 1m make-report
