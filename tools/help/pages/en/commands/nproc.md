# nproc

Says how many processors a program can use here.

    nproc [OPTIONS]

- `--all`: how many the machine has
- `--ignore=N`: leaves so many out, but says 1 at least

## Examples

    find . -name '*.png' | xargs -P $(nproc) -n 1 convert.sh
