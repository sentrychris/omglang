#!/usr/bin/env bash
# What exFAT disks are looked at with that OMG OS has written to: The Sleuth Kit,
# which has its own code for that. Used by tests/os/fat.sh and tests/os-boot.sh.

# Whether the tools for that are there: exfatprogs and sleuthkit.
exfat_tools() {
    local tool
    for tool in mkfs.exfat fsck.exfat fls icat istat blkls; do
        command -v $tool >/dev/null || return 1
    done
}

# exfat_listed <image>: what there is on an exFAT disk, as "r/r <number> <path>".
exfat_listed() {
    # A line starts with a plus for every directory it is in. A star is for what has
    # been deleted, and what is in that is gone too.
    fls -r "$1" | awk '{
        line = $0; depth = 0
        while (substr(line, 1, 1) == "+") { depth++; line = substr(line, 2) }
        sub(/^ /, "", line)
        tab = index(line, "\t"); name = substr(line, tab + 1)
        split(substr(line, 1, tab - 1), word, " ")
        if (gone != "" && depth > gone) next
        gone = ""
        if (word[2] == "*" || substr(name, 1, 1) == "$" || name ~ / \(Volume Label Entry\)$/) { gone = depth; next }
        up[depth] = name; path = up[0]
        for (i = 1; i <= depth; i++) path = path "/" up[i]
        sub(/:$/, "", word[2])
        print word[1], word[2], path
    }'
}

# exfat_take_out <image> <directory>: everything that is on it. icat gives what is on
# the disk also where the file was never written, which is zeros for everybody else.
exfat_take_out() {
    local kind nr path heap sector valid length
    heap=$(od -A n -t u4 -j 88 -N 4 "$1" | tr -d ' ')
    sector=$((1 << $(od -A n -t u1 -j 108 -N 1 "$1" | tr -d ' ')))
    exfat_listed "$1" | while read -r kind nr path; do
        case $kind in
            d/*) mkdir -p "$2/$path" ;;
            *)
                # The number says which slot of the disk the file starts with.
                read -r valid _ length < <(od -A n -w24 -t u8 -j $((heap * sector + (nr - 3) * 32 + 40)) -N 24 "$1")
                icat "$1" "$nr" | head -c "$valid" > "$2/$path"
                truncate -s "$length" "$2/$path" ;;
        esac
    done
}

# exfat_look_at_map <image> [lost]: fsck.exfat does not compare the map of clusters
# in use with the files. This does, and prints what is wrong. With `lost` there may
# be some that no file has.
exfat_look_at_map() {
    local heap per nr
    heap=$(od -A n -t u4 -j 88 -N 4 "$1" | tr -d ' ')
    per=$(od -A n -t u1 -j 109 -N 1 "$1" | tr -d ' ')
    {
        echo files
        for nr in 2 $(fls "$1" | sed -n 's/^r.r \([0-9]*\):.\$[AU].*/\1/p') $(exfat_listed "$1" | awk '{ print $2 }'); do
            istat "$1" "$nr" | sed '1,/^Sectors:/d'
        done
        echo map
        blkls -a -l "$1" | sed -n 's/^\([0-9]*\)|a$/\1/p'
    } | awk -v heap="$heap" -v per="$((1 << per))" -v lost="${2:-}" '
        $1 == "files" || $1 == "map" { part = $1; next }
        { for (i = 1; i <= NF; i++) if ($i >= heap) seen[part, int(($i - heap) / per)] = 1 }
        END {
            for (key in seen) {
                split(key, k, SUBSEP)
                if (k[1] == "files") count++
                if (k[1] == "files" && !(("map", k[2]) in seen)) print "cluster", k[2] + 2, "has a file and is not marked"
                if (k[1] == "map" && lost == "" && !(("files", k[2]) in seen)) print "cluster", k[2] + 2, "is marked and has nothing"
            }
            if (count < 3) print "nothing has a cluster"
        }' | head -n 5
}
