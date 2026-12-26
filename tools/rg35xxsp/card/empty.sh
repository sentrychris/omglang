#!/usr/bin/env bash
# empty.sh IMAGE: the card before there are files on it (needs mtools)
#
# One image is for all cards. Its partition is small enough for a card of 8 GB. What
# belongs to a card of 512 GB is there as well: tables with room for that many
# clusters of 64 KiB. So omg_bare_grow.h only has to change numbers when the card is
# larger. With tables of this size the first cluster is at 80 MiB, a multiple of what
# cards write at once.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
export MTOOLS_SKIP_CHECK=1
start=32768                             # 16 MiB: the loader is before that
sectors=$((6 * 2097152))                # 6 GiB
rm -f "$1"
"${OMG:-$here/../../../bin/omg}" "$here/card.omg" table "$1" $start $sectors
truncate -s $(((start + sectors) * 512)) "$1"
mformat -i "$1@@16M" -F -T $sectors -h 255 -s 63 -H $start -R 128 -L 65472 -c 128 -v OMGOS ::
