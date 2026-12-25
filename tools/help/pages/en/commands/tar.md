# tar

Puts many files into one, with their folders, rights and times, and takes
them out again.

    tar -czf ARCHIVE.tar.gz FILE...
    tar -xf ARCHIVE [FILE]...
    tar -tf ARCHIVE

- `-c`: makes an archive
- `-x`: takes everything out, or only what you name
- `-t`: lists what is in it
- `-f FILE`: the archive
- `-z`: packs with gzip; what an archive is packed with is noticed by itself
  when it is read
- `-j`, `-J`: bzip2 and xz, which can only be unpacked so far
- `-v`: says the names
- `-C FOLDER`: goes there first
- `-k`: replaces nothing
- `-p`: keeps rights exactly
- `-m`: the files get the time of now
- `-O`: writes what is in the files to standard output
- `-h`: takes what links lead to
- `-T FILE`: takes the names from a file
- `-X FILE`: leaves out names that fit the patterns in a file;
  `--exclude=PATTERN` those that fit this one
- `--strip-components=N`: takes so many folders off the names
- `--owner=USER`, `--group=GROUP`, `--mtime=DATE`: writes these into the archive
- `--numeric-owner`: numbers in place of names
- `--sort=name`: puts them in by name, so that the same files make the same
  archive
- `-a`: goes by the ending of the archive's name
- `-o`: files that are unpacked belong to you, also when you are root

Nothing is ever written outside the folder in which you unpack.

## Examples

    tar -czf pictures.tar.gz Pictures
    tar -xf program-1.0.tar.xz -C /tmp

See also [zip](zip.md), which Windows can open, and the program Files, where a
click does it.
