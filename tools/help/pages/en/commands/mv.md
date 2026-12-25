# mv

Moves files and folders, or gives them another name.

    mv [OPTIONS] OLD NEW
    mv [OPTIONS] FILE... FOLDER

- `-i`: asks before it replaces something
- `-n`: replaces nothing
- `-f`: replaces without a question, also what cannot be written to
- `-T`: the last name is the new one, also when there is a folder of that name
- `-t FOLDER`: where to, said first
- `-v`: says what it moves

On the same disk that takes no time, whatever the size. To another disk it
copies first and removes the old one at the end, so nothing is lost when it
is interrupted.

See also [cp](cp.md), [rm](rm.md).
