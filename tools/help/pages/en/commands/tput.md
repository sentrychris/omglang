# tput

Does something with the terminal from a script: colours, bold letters, where
the cursor is.

    tput [OPTIONS] NAME [NUMBER]...

Names that are often needed: `bold`, `smul` and `rmul` for underlined, `setaf N`
and `setab N` for the colour of letters and background from 0 to 15, `sgr0` for
everything as before, `cols` and `lines` for how large it is, `cup ROW COLUMN`,
`clear`, `civis` and `cnorm` for a cursor that is hidden and shown.

- `-T TERMINAL`: as this terminal would, not as `TERM` says
- `-S`: reads the names, one in each line
- `-V`, `-x`: without effect

## Examples

    echo "$(tput bold)Look here$(tput sgr0)"
    printf '%*s\n' "$(tput cols)" 'at the right edge'
