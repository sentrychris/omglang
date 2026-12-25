# ssh

Works on another computer, in a terminal here.

    ssh [OPTIONS] [USER@]COMPUTER [COMMAND [WORD]...]

Without a command it opens a shell there, and `exit` ends it. Everything between the two
computers is encrypted.

The first time, it shows the key of the other computer and asks whether it is right. Compare
it with what the computer itself shows. After that only this key counts: if another one
comes, either the computer was set up anew, or somebody stands in between, and `ssh`
does not go on.

With a key of your own you need no password there: [ssh-keygen](ssh-keygen.md) makes one,
and [ssh-copy-id](ssh-copy-id.md) takes it to the other computer.

- `-p PORT`: the port, if it is not 22
- `-l USER`: who you are there; the same as `USER@`
- `-i FILE`: with this key
- `-J COMPUTER`: by way of another computer that lets you in; several with commas
- `-F FILE`: these settings in place of `~/.ssh/config`
- `-o WORD=VALUE`: one setting, as it would be in that file
- `-t`: a terminal also for a command, for programs that fill the window; `-T`: none
- `-n`: the command gets nothing from the keyboard
- `-N`: no command, only ports
- `-s`: the command is the name of a subsystem
- `-L PORT:COMPUTER:PORT`: a port here leads to a computer that is seen from over there
- `-R PORT:COMPUTER:PORT`: a port over there leads to a computer that is seen from here
- `-D PORT`: programs here choose for themselves where to (SOCKS)
- `-W COMPUTER:PORT`: joins this program itself to a port that is seen from over there
- `-g`: other computers may use the ports of `-L` and `-D` too
- `-e LETTER`: begins a command to `ssh` itself, `~` without this option; `none` for no letter
- `-c CIPHERS`, `-m SUMS`: only these ways to encrypt, with commas
- `-G`: shows the settings that would count, and does nothing
- `-v`: tells what it does; `-q`: says less
- `-V`: which program this is

`-a`, `-x`, `-k`, `-K`, `-C`, `-y`, `-4` and `-6` are taken and change nothing. `-A`, `-b`, `-E`,
`-f`, `-X` and `-Y` are not there yet, and say so.

When a computer does not answer any more: `Enter`, then `~` and `.` end the connection.

## Examples

    ssh ada@kitchen
    ssh ada@kitchen 'df -h'
    ssh -L 8080:localhost:80 ada@kitchen

The last one shows the web server of `kitchen` at `http://localhost:8080` here.

Files go with [scp](scp.md) and [sftp](sftp.md), or in a window with
[network folders](../programs/network.md). To let others in here, see [sshd](sshd.md).
