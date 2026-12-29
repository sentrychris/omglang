# sshd

Lets others log in to this computer with [ssh](ssh.md). It is off until you turn it on, on
the page "Remote login" of the [settings](../programs/settings.md) or with

    admin service on sshd
    admin firewall allow tcp 22 from network

The second line opens the firewall for the network that this computer is in. Without `from
network` everybody may try, also from the internet if your router lets them.

- Who has a user here with a password gets in with it, or with a key that is in
  `~/.ssh/authorized_keys`. `root` gets in only with a key.
- People see the key of this computer the first time. This shows what they should see:
  `ssh-keygen -l -f /etc/ssh/ssh_host_ed25519_key.pub`
- `admin service off sshd` turns it off again. Whoever is in stays in.

Settings are in `/etc/ssh/sshd_config`, with the words that OpenSSH uses. A word that it does
not know stops it with a message.

- `-t`: only looks whether the settings make sense
- `-f FILE`: other settings
- `-p PORT`: another port than 22
- `-h HOSTKEY`: this key for the computer
- `-o WORD=VALUE`: one setting

Who came and who was not let in is in `/var/log/sshd.log`: `admin service log sshd`.
See also [service](service.md) and [firewall](firewall.md).
