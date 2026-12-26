# the first 80 columns, with numbers of cards replaced
expand $1 | cut -c1-80 | sed -E 's/ *$//; s/(\]|\]Deleted |^real   )[0-9]+: (t[a-z]?|eth0)/\1N: \2/; s/^(.{78}).*/\1/'
