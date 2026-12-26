#!/bin/bash
# apply.sh DIR: DIR is a copy of bin/x64. The programs that the `omg` beside it
# builds look after their memory from now on: see checked.omg.
set -eu
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
names="$(sed -n 's/^proc \([a-z_0-9]*\)(.*/\1/p' "$here/checked.omg" | tr '\n' ' ')"
for file in core builtins linux windows; do
    awk -v names="$names" '
        BEGIN { split(names, all, " "); for (k in all) checked[all[k]] = 1 }
        /^proc / {
            name = $2; sub(/\(.*/, "", name)
            page = name == "rt_node_page"
            if (name in checked) sub(/^proc /, "proc plain_")
        }
        # The nodes of a new page were never in use.
        page { gsub(/rt_node_free\(/, "plain_rt_node_free(") }
        { print }
    ' "$1/$file.omg" > "$1/$file.new"
    mv "$1/$file.new" "$1/$file.omg"
done
cat "$here/checked.omg" >> "$1/core.omg"
