# unzip

Takes files out of a `.zip`.

    unzip [OPTIONS] ARCHIVE [PATTERN]...

- `-d FOLDER`: puts them there
- `-l`: only lists what is in it
- `-t`: only looks whether it is sound
- `-p`: writes what is in the files to standard output
- `-o`: replaces files that are there; `-n` replaces none, as without it
- `-j`: all in one folder
- `-x PATTERN`: leaves these out
- `-C`: capital and small letters are the same in the patterns
- `-L`: makes all names small
- `-D`: gives folders the time of now, and not the one they had; `-DD` the files too
- `-q`: says less
- `-O SET`: the character set of the names, such as `CP866`, when they come out wrong

Old programs do not say in which character set the names of the files are. `unzip` finds
out from the names and from your language.

Nothing is ever written outside the folder in which you unpack.

See also [zip](zip.md), and the program Files, where a click does it.
