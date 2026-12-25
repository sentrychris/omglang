# basename, dirname

Takes a path apart: `basename` says its last part, and `dirname` what comes
before that.

    basename PATH [ENDING]
    basename -a [-s ENDING] PATH...
    dirname PATH...

- `-a`: every word is a path
- `-s ENDING`: takes this off the end of the name, and every word is a path
- `-z`: ends each answer with a zero byte, not with a new line

## Examples

    basename /home/ada/letter.txt       # letter.txt
    basename /home/ada/letter.txt .txt  # letter
    dirname /home/ada/letter.txt        # /home/ada
