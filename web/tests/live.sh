#!/bin/bash
# live.sh SITE: compares every file of SITE with https://versyx.digital/omglang/.
cd "$1"; T=$(mktemp -d)
find . -type f | sed 's#^\./##' | xargs -P 8 -I{} bash -c 'f="$1"; o="$2/$(echo "$f" | tr / _)"; c=$(curl -s --compressed -m 60 -H "Cache-Control: no-cache" -o "$o" -w "%{http_code}" "https://versyx.digital/omglang/$f?v=$RANDOM"); if [ "$c" != 200 ]; then echo "$c $f"; elif ! cmp -s "$f" "$o"; then echo "differs $f"; fi' _ {} "$T"
echo "compared $(find . -type f | wc -l) files"; rm -r "$T"
