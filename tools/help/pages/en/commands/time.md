# time

Says how long a command takes, and how much of that the processor was at
work.

    time [OPTIONS] COMMAND [ARGUMENT]...

- `-p`: in the form of POSIX
- `-o FILE`: writes it into a file; `-a` at its end

For a pipe write `time sh -c 'one | two'`.
