#!/usr/bin/env bash
# The filesystem of OMG OS as Linux programs (tests/os/files.omg and tests/os/tree.omg),
# with a disk that is memory: random changes compared with a model, power cuts, disks and
# memory that fail, and disks that somebody made to do harm. Then the kernel's code and
# tools/os/omgfs.omg each read what the other one has made. Called by tests/os.sh.
#
#   files.sh <directory> [times]
#
# In the directory are the programs files, few (the same with hashes that are often equal
# and few entries in a block of the tree), tree, rules and rescue
# (tests/fixtures/os/omgfs-rules.omg and omgfs-rescue.omg). With `times` there are that many times as many runs:
# 10 takes some minutes, and is for whoever has changed the filesystem.
#
# Prints "ok <what>" for each part, or what was wrong.

export LC_ALL=C.UTF-8
cd "$1" || exit 1
TIMES=${2:-1}

# part <what> <last words of what it says> <command...>
part() {
    local what=$1 last=$2 out rc=0
    shift 2
    out=$("$@" 2>&1) || rc=$?
    case $out in
        *"$last") [ "$rc" = 0 ] && return 0 ;;
    esac
    echo "$what: $* ended with $rc: $(tail -n 8 <<< "$out")"
    return 1
}

# done_with <what> <results...>: "ok" if all of them were 0.
done_with() {
    local what=$1 r
    shift
    for r; do [ "$r" = 0 ] || return 0; done
    echo "ok $what"
}

random() {
    local bad=0 i
    for ((i = 1; i <= TIMES; i++)); do
        part "random changes" " times" ./files random "$i" 4000 "$((i * 700 + 1500))" "r$i.img" || bad=1
        # So small that it is nearly always full.
        part "a small disk" " times" ./files random "$((i + 100))" 6000 64 || bad=1
        part "hashes that are equal" " times" ./few random "$((i + 200))" 4000 3000 || bad=1
    done
    done_with "random changes" "$bad"
    bad=0
    for ((i = 1; i <= TIMES; i++)); do
        part "tree" "everything is there" ./tree random "$i" 60000 20000 || bad=1
        part "small tree" "everything is there" ./tree random "$((i + 100))" 30000 3000 || bad=1
    done
    done_with "random changes of the tree" "$bad"
}

bounds() {
    local levels upper out
    for levels in 2 3; do
        for upper in 0 1; do
            if ! out=$(./tree bounds "$levels" "$upper" 2>&1) ||
                [[ $out != *"misplaced separator detected" ]] ||
                [ "$(grep -c '^\[FS\] Tree ' <<< "$out")" != 1 ] ||
                [[ $out != *"[FS] Tree after "* ]]; then
                echo "tree bounds $levels $upper: $out"
                return 1
            fi
        done
    done
    echo "ok bounds of the next leaf"
}

others() {
    local bad=0
    part "a tree that others write to" "the disk keeps what it had" ./tree meets || bad=1
    part "a block that others write to" "the disk keeps what it had" ./tree worn || bad=1
    done_with "mistakes of others" "$bad"
}

cuts() {
    local bad=0 i
    for ((i = 1; i <= TIMES; i++)); do
        part "power cuts" "one before it" ./files cut "$((i + 30))" 150 3000 5 || bad=1
        part "power cuts" "one before it" ./files cut "$((i + 60))" 300 900 3 || bad=1
        part "power cuts" "one before it" ./few cut "$((i + 90))" 100 900 3 || bad=1
    done
    done_with "power cuts" "$bad"
}

faults() {
    local bad=0 i
    for ((i = 1; i <= TIMES; i++)); do
        part "errors of the disk" "from the last commit" ./files errors "$((i + 30))" 150 3000 200 || bad=1
    done
    done_with "errors of the disk" "$bad"
    bad=0
    for ((i = 1; i <= TIMES; i++)); do
        part "no memory" "had no memory" ./files memory "$((i + 30))" 150 3000 150 || bad=1
    done
    done_with "no memory" "$bad"
    bad=0
    for ((i = 1; i <= TIMES; i++)); do
        part "hostile disks" "survived" ./files hostile "$((i + 30))" 60 3000 250 || bad=1
    done
    done_with "hostile disks" "$bad"
}

special() {
    local bad=0 name
    for name in hash sizes holes links full refused unread reap-read reap-memory reap-repeated names attrs times versions large; do
        part "special cases" "the special cases are done" ./files special "$name" || bad=1
    done
    done_with "special cases" "$bad"
}

# same <image>: both list the same, with the same contents, and neither finds a fault.
same() {
    ./files look "$1" > "$1.kernel" 2>&1 || { echo "the kernel's code on $1: $(tail -n 5 "$1.kernel")"; return 1; }
    ./rules look "$1" > "$1.tools" 2>&1 || { echo "omgfs.omg on $1: $(tail -n 5 "$1.tools")"; return 1; }
    [ "$(wc -l < "$1.kernel")" -gt 20 ] || { echo "$1 has nearly nothing in it"; return 1; }
    diff <(sort "$1.kernel") <(sort "$1.tools") > "$1.diff" || { echo "$1 is not the same for both: $(head -n 6 "$1.diff")"; return 1; }
    rm -f "$1"*
}

each_other() {
    local bad=0 i
    ./rules rules.img > rules.txt 2>&1 || bad=1
    grep -q "^omgfs ok" rules.txt || { echo "omgfs-rules: $(tail -n 8 rules.txt)"; bad=1; }
    done_with "outside of the kernel" "$bad"
    bad=0
    same rules.img || bad=1
    for ((i = 1; i <= TIMES; i++)); do same "r$i.img" || bad=1; done
    done_with "both read the same" "$bad"
}

repaired() {
    local bad=0 image images=0
    ./rescue 1 "$((TIMES * 60))" repaired > rescue.txt 2>&1 || bad=1
    grep -q "^omgfs-rescue ok" rescue.txt || { echo "omgfs-rescue: $(tail -n 8 rescue.txt)"; bad=1; }
    done_with "repaired disks" "$bad"
    bad=0
    for image in repaired*.img; do
        [ -e "$image" ] || continue
        images=$((images + 1))
        same "$image" || bad=1
    done
    [ "$images" -gt 20 ] || { echo "only $images repaired disks"; bad=1; }
    done_with "both read the same on repaired disks" "$bad"
}

(random; bounds; others; each_other) > one.txt 2>&1 &
(cuts; repaired) > two.txt 2>&1 &
special > three.txt 2>&1 &
faults > four.txt 2>&1
wait
cat one.txt two.txt three.txt four.txt
