# wget asks a small web server (webserver.omg), which writes down what it was asked.
unset http_proxy https_proxy all_proxy
try() { tries=0; until "$@"; do [ $tries -lt 100 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
webserver 17022 log > /dev/null &
at=http://127.0.0.1:17022
try wget -q -t 1 -O ready $at/empty; rm -f ready log
t() { printf '%s\n' "\$ wget $*"; wget "$@"; echo "= $?"; if [ -f log ]; then cat log; rm log; fi; }

echo "-- names"
t $at/file; cat file
t -q $at/file $at/file; ls
t -nv $at/ $at/dir/ "$at/a%20b.txt" "$at/file?x=1&y=/2" "$at/file%2Fx"; ls
t -P in/side -q $at/file; ls in/side
t -nc $at/file; ls
t -O all $at/file $at/chunks; cat all
t -O all $at/missing; wc -c < all
t -q -O - $at/file $at/until
t -q $at/to; cat to
t -q --trust-server-names $at/to; ls
t -q --content-disposition $at/named; cat given.txt
t $at/missing; ls missing 2> /dev/null
TZ=UTC date -r file +%F
echo "-- going on"
printf 'one\ntwo\n' > range
t -c $at/range; cat range
t -c $at/range; cat range
printf 'one' > file5
t -c $at/file5
t -q -c $at/file6; cat file6
t -q --waitretry=0 $at/cut; cat cut
t -q -t 2 --waitretry=0 $at/silent
t -q -t 1 -T 1 $at/slow; cat slow
echo "-- only what is newer"
t -N $at/dated; TZ=UTC date -r dated +%F
t -N $at/dated; ls dated*
echo "-- sending"
printf 'line 1\nline 2\n' > lines
t -q -O - --post-data 'a=1&b=2' $at/echo
t -q -O - --post-file lines $at/echo
t -q -O - --method put --body-data abc $at/echo
t -q -O - --method PATCH --body-file lines $at/echo
t -q -O - --method DELETE $at/echo
t -q -O - --post-data x $at/see
t -q -O - --post-data x $at/same
t -q -O - -U me --referer=http://from/ --header='X-A: b' --header 'Accept: text/html' $at/file
echo "-- who asks"
t -q -O - --user me --password secret $at/private
t -q -O - --user me --password wrong $at/private
t -q -O - http://me:secret@127.0.0.1:17022/private
t -q -O - $at/private
t -q -O - --auth-no-challenge --user me --password secret $at/file
echo "-- cookies"
t -q -O - --save-cookies jar --keep-session-cookies $at/cookie $at/echo; cut -f 6,7 jar | grep '^[ab]' | sort
t -q -O - --load-cookies jar $at/echo
t -q -O - --no-cookies $at/cookie $at/echo
echo "-- is it there?"
t --spider $at/file
t --spider $at/missing; ls missing 2> /dev/null
echo "-- lists"
printf '%s\n' $at/file7 "" $at/file8 > list
t -q -i list; ls file7 file8
printf '%s\n' $at/file9 | t -q -i -; ls file9
echo "-- packed"
t -q -O - --compression=auto $at/gzip
t -q -O packed $at/gzip; gzip -dc packed
echo "-- what goes wrong"
t
t --nosuch $at/file
t http://127.0.0.1:17029/
t foo://127.0.0.1/
t --max-redirect=2 $at/round
t --max-redirect=0 $at/to
t -t 2 --waitretry=0 $at/broken
t -q $at/missing http://127.0.0.1:17029/ $at/file
t -O /nosuch/dir/x $at/file
t --retry-on-http-error=503 --waitretry=0 -q -O - $at/twice
echo "-- through another one"
http_proxy=$at t -q -O - http://example.com/echo
http_proxy=$at t -q -O - --no-proxy $at/echo
wget -q -O - $at/end; wait
