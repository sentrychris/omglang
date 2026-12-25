# zip

Puts files into a `.zip`, which every system can open.

    zip [OPTIONS] ARCHIVE FILE...

What is in the archive already stays, and files of the same name are
replaced.

- `-r`: folders with all that is in them
- `-d`: removes files from the archive
- `-x PATTERN`: leaves these out
- `-j`: without the folders in the names
- `-D`: without entries for the folders themselves
- `-y`: links as links
- `-0` to `-9`: from not packed to small
- `-q`: says less

## Examples

    zip -r pictures.zip Pictures
    zip -d pictures.zip '*.tmp'

See also [unzip](unzip.md), [tar](tar.md).
