# install

Copies programs to where they belong, with the rights that they need there.
Scripts that build something use it.

    install [OPTIONS] FILE COPY
    install [OPTIONS] FILE... FOLDER
    install -d [OPTIONS] FOLDER...

A program that is running goes on as it was: its file is replaced, and not
written into.

- `-m MODE`: the rights, `755` without it; see [chmod](chmod.md)
- `-o USER`: whom it is to belong to
- `-g GROUP`: which group it is to belong to
- `-d`: makes folders
- `-D`: makes the folders that are missing on the way
- `-p`: keeps the times
- `-t FOLDER`: where to, said first
- `-T`: the last name is that of the copy, also when there is a folder of that
  name
- `-c`: means nothing; old scripts say it
- `-v`: says what it does
- `-s`: without effect: the programs of OMG have nothing that could be taken out

See also [cp](cp.md).
