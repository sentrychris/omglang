# ssh-keygen

Makes the keys for ssh, and looks after them.

    ssh-keygen [-f FILE] [-C COMMENT] [-N PASSWORD]

Without options it makes a key of your own, `~/.ssh/id_ed25519`, and asks for a password
for it. Whoever has the file and the password can log in as you; nobody needs to
see that file. The one with `.pub` at the end is for others: [ssh-copy-id](ssh-copy-id.md)
takes it to a computer.

- `-f FILE`: this file
- `-C COMMENT`: what stands behind the key, to tell several apart
- `-N PASSWORD`: the new password; better leave it out, then it asks, because other
  programs can see what stands here
- `-P PASSWORD`: the password the key has now
- `-l`: the short form of a key, to compare it with what another computer shows
- `-y`: the public part of a key
- `-p`: another password for a key
- `-c`: another comment
- `-F COMPUTER`: the key that you know of this computer
- `-R COMPUTER`: forgets it, after the computer was set up anew
- `-A`: makes the keys of this computer itself, for root; [sshd](sshd.md) does that by itself
- `-t ed25519`: the kind of key; there is no other here
- `-q`: says nothing

`-H`, `-b`, `-a` and `-v` are taken and change nothing.

## Examples

    ssh-keygen
    ssh-keygen -l -f /etc/ssh/ssh_host_ed25519_key.pub
    ssh-keygen -R kitchen
