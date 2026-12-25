# mktemp

Makes an empty file for a script that needs one for a moment, with a name
that nobody can guess, and says what it is called.

    mktemp [OPTIONS] [NAME]

At least three `X` at the end of the name become letters. Without a name it
is in `/tmp`. Nobody else can read it.

- `-d`: a folder
- `-p FOLDER`: in this folder
- `-t`: in the folder for such files, whatever the name is
- `--suffix=TEXT`: puts this behind the name
- `-u`: only says a name, and makes nothing
- `-q`: does not complain
- `-T`: the name is a pattern, and the file goes to where files for a while
  belong; `-t` does nearly the same

## Examples

    list=$(mktemp)
    trap 'rm -f "$list"' EXIT
