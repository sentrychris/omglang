# sshd

Lets others in on this computer with ssh, and lets them copy files.

    sshd [-t] [-p PORT] [-f FILE] [-h KEYFILE] [-o WORD=VALUE]

It is a service, and off until you turn it on. The firewall lets nobody in by itself
either, so it takes two commands:

    admin service on sshd
    admin firewall allow tcp 22 from network

Now other computers in the house get in with `ssh NAME@ADDRESS`. The first time they are shown
a key. This shows it here, to compare:

    ssh-keygen -l -f /etc/ssh/ssh_host_ed25519_key.pub

Who gets in: users of this computer, with their password or with a key that is in their
`~/.ssh/authorized_keys`. Root only gets in with a key, and somebody without a password not
at all without one. After a wrong password that address has to wait a little.

`admin service off sshd` ends it. Whoever is in stays in. `service log sshd` shows who came, and
who was turned away.

- `-t`: only looks whether the settings make sense
- `-p PORT`: at this port
- `-f FILE`: these settings in place of `/etc/ssh/sshd_config`
- `-h KEYFILE`: with this key of the computer
- `-o WORD=VALUE`: one setting, as it would be in that file

`-D`, `-d` and `-e` are taken and change nothing: it never goes to the background by itself.

## Settings

They are in `/etc/ssh/sshd_config`, a line for each. The file is not there at first. The most
useful ones:

    Port 2222
    PasswordAuthentication no
    AllowUsers ada

`sshd` does not start with a word that it does not know, so that nobody relies on
something that is not done. See also [service](service.md) and [firewall](firewall.md).
