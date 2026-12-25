# Network folders

Opens folders of other computers: of Windows, of a NAS, and of computers with SSH.

It lists the computers on your network that have folders for others. Two clicks on one
show its folders, and two clicks on a folder open it. Then the [file manager](files.md) shows
it, and every program can open and save files there. In the file manager it stands at the
left, and "Network folders..." in its menu Go opens this window.

- A computer that is not in the list can be opened by its address, such as `smb://nas/photos`
  or `sftp://ada@nas/srv/music`
- The first time, a computer with SSH shows its key. Compare it with the one that
  the computer itself shows. You are asked only once
- "As a guest": without a name, where the other computer allows that
- "Remove from the list": forgets an address that you have opened before

Your password is not stored anywhere: once this window has been closed, it is asked for
again for the next folder. When you log out, all folders are closed.

## When something does not work

- **Nobody is found**: many computers do not say that they are there. Try the address
- **The name or the password is not right**: what counts is your name on the other
  computer. For Windows that is often the mail address of your account there
- **It only knows the old SMB 1**: that way is not safe, and is not offered here. Often a
  newer one can be chosen in the settings of the other computer
- **It does not answer any more**: programs get an error after some seconds. The folder
  works again when the computer is back

Folders cannot be shared from here yet. With SSH other computers can reach yours:
see [sshd](../commands/sshd.md). In a terminal there is [omg-folder](../commands/omg-folder.md).
