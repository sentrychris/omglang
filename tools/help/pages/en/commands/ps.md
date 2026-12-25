# ps

Lists the programs that are running. Without options those of this terminal.

    ps [OPTIONS]

- `-e`: all programs
- `-f`: who has started each, and when
- `-l`: what the kernel thinks of them
- `-p NUMBERS`: only these
- `-o COLUMNS`: only these columns, such as `pid,ppid,user,rss,time,args`
- `-A`: the same as `-e`; `-a` and `-x` say so as well
- `-w`: without effect, as no line is cut off
- `aux`: without a minus: all of them, with the part of the processor and the
  memory they take

## Examples

    ps -ef | grep sound
    ps -e -o rss,comm | sort -n | tail

See also [top](top.md), [pgrep](pgrep.md), [kill](kill.md), and the program System
monitor on the desktop.
