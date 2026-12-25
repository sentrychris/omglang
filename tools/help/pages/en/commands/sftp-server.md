# sftp-server

Reads and writes files for scp and sftp on another computer.

    sftp-server [-R]

[sshd](sshd.md) starts it, with the rights of whoever has logged in. By itself it is of
no use in a terminal.

- `-R`: files can only be read
