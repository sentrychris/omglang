# tee

Writes what it reads into a file, and hands it on as well.

    COMMAND | tee [OPTIONS] FILE...

- `-a`: writes at the end of the file, and does not replace it
- `-i`: Ctrl+C does not end it
- `-p`: without effect

## Examples

    build.sh | tee log.txt
    echo 'one line' | admin tee -a /etc/hosts
