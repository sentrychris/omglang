# ssh

Logs in to another computer and gives you a shell there, or runs one command.

    ssh [OPTIONS] [USER@]HOST [COMMAND [WORD]...]

What is typed and shown is encrypted. The first time it shows the key of the other computer
and asks whether that is the right one; whoever looks after that computer can tell. After
that it only takes this key, and refuses when there is another one.

- `-p PORT`: another port than 22
- `-l USER`: as this user, like `USER@HOST`
- `-i KEYFILE`: with this key
- `-J HOST`: on the way over this computer
- `-t`: a terminal for a command too, for programs that fill the screen; `-T`: none
- `-N`: no command, for forwarded ports only
- `-L PORT:HOST:PORT`: a port here leads to HOST, as the other computer sees it
- `-R PORT:HOST:PORT`: a port there leads to HOST, as this computer sees it
- `-D PORT`: programs here choose themselves where to go from there (SOCKS)
- `-W HOST:PORT`: what is read and written goes to HOST
- `-g`: other computers may use the forwarded ports here too
- `-n`: reads nothing
- `-s`: the command is the name of a subsystem
- `-e CHARACTER`: another sign than `~` for the commands below, or `none`
- `-F FILE`: other settings than `~/.ssh/config`
- `-o WORD=VALUE`: one setting
- `-G`: only shows the settings that would count
- `-v`: says what happens; `-q`: does not
- `-V`: which version this is

At the beginning of a line, `~.` ends a connection that does not move any more, and `~?`
shows what else there is.

## Examples

    ssh ada@kitchen
    ssh ada@kitchen 'df -h'
    ssh -L 8080:localhost:80 ada@kitchen

With a key you need no password: [ssh-keygen](ssh-keygen.md) makes one, and
[ssh-copy-id](ssh-copy-id.md) brings it over. For files there are [scp](scp.md) and
[sftp](sftp.md). To let others in here, see [sshd](sshd.md).
