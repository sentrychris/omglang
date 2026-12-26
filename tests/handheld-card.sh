#!/bin/bash
# The card of the RG35XXSP: one image is for all sizes (tools/rg35xxsp/card/empty.sh), and
# the first start makes room for the whole card (tools/rg35xxsp/omg_bare_grow.h). Files are
# the cards here, empty where nothing was written, so they take little room.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

cd "$REPO_ROOT"

HC_W="$TMPDIR_TEST/handheld-card"
mkdir -p "$HC_W"
export MTOOLS_SKIP_CHECK=1

section "One card image for all sizes"

hc_missing=
for hc_p in cc mformat mcopy mtype fsck.fat; do command -v "$hc_p" > /dev/null || hc_missing="$hc_missing $hc_p"; done
if [ "$(uname -s)" != Linux ] || [ -n "$hc_missing" ]; then
    [ "${OMG_OS_REQUIRE_QEMU:-0}" = 0 ] || fail "what it takes is there" "missing:$hc_missing"
    echo "  (skipped: it takes Linux and$hc_missing)"
    end_suite
fi
if ! hc_out=$(cc -O2 -Wall -Wextra -Werror -Itools/rg35xxsp -o "$HC_W/grow" tests/fixtures/handheld/grow.c 2>&1) ||
    ! hc_out=$(OMG="$OMG_NATIVE" tools/rg35xxsp/card/empty.sh "$HC_W/image" 2>&1); then
    fail "it builds" "$hc_out"
    end_suite
fi
pass "it builds"
echo "a game" > "$HC_W/game"
mcopy -i "$HC_W/image@@16M" "$HC_W/game" ::game.gb
assert_eq "it is for cards of 8 GB, of which some have less" "yes" "$([ "$(stat -c %s "$HC_W/image")" -lt 7000000000 ] && echo yes)"

# hc_card <bytes>: a card of that size, on which the image was written.
hc_card() {
    cp --sparse=always "$HC_W/image" "$HC_W/card"
    truncate -s "$1" "$HC_W/card"
}
hc_put() { printf "$2" | dd of="$HC_W/card" bs=1 seek="$1" conv=notrunc status=none; }

# What fsck.fat finds, without a number that it is right to miss: the first one that mounts
# the card counts what is free.
hc_state() {
    "$HC_W/grow" part "$HC_W/card" "$HC_W/part" || echo "no partition"
    fsck.fat -n "$HC_W/part" 2>&1 | grep -v '^fsck.fat\|^Free cluster summary uninitialized' | sed "s|^$HC_W/part: ||"
    mtype -i "$HC_W/card@@16M" ::game.gb 2>&1
}

while read -r hc_name hc_bytes hc_sectors hc_clusters; do
    hc_card "$hc_bytes"
    assert_eq "$hc_name: it takes four writes" "1 from 12582912 to $hc_sectors, writes 4" "$("$HC_W/grow" grow "$HC_W/card")"
    assert_eq "$hc_name: whole, and with its files" "2 files, 2/$hc_clusters clusters
a game" "$(hc_state)"
    assert_eq "$hc_name: the next start has nothing to do" "0 from 0 to 0, writes 0" "$("$HC_W/grow" grow "$HC_W/card")"
done <<'EOF'
8GB 7300000000 14221312 110080
64GB 62534975488 122101760 952896
512GB 511000000000 998006784 7795904
3TB 3000000000000 1072824064 8380414
EOF

section "When the power goes away, or the card takes no more"

# With what an older card had in the tables: that is written over, in 4 places.
hc_dirty() {
    hc_card 62534975488
    local at
    for at in 1500000 3700000; do hc_put $((16777216 + 65536 + at)) "junk"; hc_put $((16777216 + 65536 + 33521664 + at)) "junk"; done
}
hc_dirty
hc_all=$("$HC_W/grow" grow "$HC_W/card" | sed 's/.*writes //')
assert_eq "what an older card had in the tables is gone" "8" "$hc_all"
assert_eq "and the card is whole" "2 files, 2/952896 clusters
a game" "$(hc_state)"
for hc_how in cut fail; do
    hc_n=0 hc_bad=
    while [ "$hc_n" -lt "$hc_all" ]; do
        hc_dirty
        hc_said=$("$HC_W/grow" grow "$HC_W/card" $hc_how "$hc_n")
        [ "$hc_how" = cut ] || [ "${hc_said%% *}" = -1 ] || hc_bad="$hc_bad after $hc_n it says $hc_said;"
        # Its first sector and the copy of that may differ now: the next start writes both.
        hc_now=$(hc_state | sed '/^There are differences between boot sector and its backup/,/^  Not automatically fixing this/d')
        [ "$hc_now" = "2 files, 2/97280 clusters
a game" ] || hc_bad="$hc_bad after $hc_n: $hc_now;"
        hc_said=$("$HC_W/grow" grow "$HC_W/card")
        [ "${hc_said%, *}" = "1 from 12582912 to 122101760" ] || hc_bad="$hc_bad after $hc_n the next start says $hc_said;"
        hc_now=$(hc_state)
        [ "$hc_now" = "2 files, 2/952896 clusters
a game" ] || hc_bad="$hc_bad after $hc_n and the next start: $hc_now;"
        hc_n=$((hc_n + 1))
    done
    assert_eq "$hc_how after each of its writes: a whole card, and the next start finishes it" "" "$hc_bad"
done

section "Cards that stay as they are"

hc_same() { assert_eq "$1" "0 from 0 to 0, writes 0" "$("$HC_W/grow" grow "$HC_W/card")"; }
hc_card $((6 * 1073741824 + 16777216))
hc_same "one that is as large as the image"
hc_card $((6 * 1073741824 + 20000000))
hc_same "one with less than 4 MiB more"
hc_card 5000000000
hc_same "one that is smaller"
hc_card 62534975488
hc_put 466 '\x01'
hc_same "one with a second partition"
hc_card 62534975488
hc_put 450 '\xee'
hc_same "one with a GPT"
hc_card 62534975488
hc_put $((16777216 + 82)) 'EXFAT'
hc_same "one with another file system"
hc_card 62534975488
hc_put $((16777216 + 6 * 512 + 82)) 'none'
hc_same "one without the second copy of its first sector"
# As the first card was made: its tables have room for this size and no more.
rm -f "$HC_W/card"
"$OMG_NATIVE" tools/rg35xxsp/card/card.omg table "$HC_W/card" 32768 122105856
truncate -s 62534975488 "$HC_W/card"
mformat -i "$HC_W/card@@16M" -F -T 122105856 -h 255 -s 63 -H 32768 -c 64 -v OMGOS ::
hc_same "one that was made for its size"

end_suite
