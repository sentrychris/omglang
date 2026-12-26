# curl asks a small web server (webserver.omg), which writes down what it was asked.
unset http_proxy https_proxy all_proxy
try() { tries=0; until "$@"; do [ $tries -lt 100 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
webserver 17021 log > /dev/null &
at=http://127.0.0.1:17021
try curl -s -o ready $at/empty; rm -f ready log
t() { printf '%s\n' "\$ curl $*"; curl -sS "$@"; echo "= $?"; if [ -f log ]; then cat log; rm log; fi; }

echo "-- showing"
t $at/text
t 127.0.0.1:17021/text
t -i $at/text
t -I $at/text
t -i $at/hello
t $at/chunks $at/until
t $at/empty
t $at/none
t "$at/a%20b.txt?x=%26#part"
t $at/missing
echo "-- saving"
t -o one $at/text; cat one
t -O $at/file.txt; cat file.txt
t -O $at/file1 -O $at/file2; cat file1 file2
t -o a -o b $at/text $at/chunks; cat a b
t -O "$at/a%20b.txt"; cat a%20b.txt
t -O $at/; ls
t -o empty $at/empty; wc -c < empty
t -f -o failed $at/missing; ls failed 2> /dev/null
t --create-dirs -o deep/er/x $at/text; cat deep/er/x
t --output-dir deep -O $at/file3; cat deep/file3
t -OJ $at/named; cat given.txt
t -OJ $at/named
t -R -o dated $at/text; TZ=UTC date -r dated +%F
t -o "part_#1_#2" "$at/file{a,b}[08-10]"; ls part_*
t "$at/file[a-c:2]"
t -g "$at/file%5Ba%5D"
echo "-- sending"
printf 'line 1\nline 2\n' > file
t -d a=1 -d 'b=x y&c' $at/echo
t -d @file --data-raw @file --data-binary @file $at/echo
t --data-urlencode 'a=x y&z/ä' --data-urlencode '=p=q' --data-urlencode 'n@file' --data-urlencode @file $at/echo
t -G -d a=1 -d b=2 "$at/echo?c=3"
t --json '{"a": 1}' $at/echo
t -F a=1 -F f=@file -F 'g=<file' -F 'h=@file;type=text/x;filename=other.txt' -F 'i=x;type=text/y' $at/echo
t --form-string 'a=@x;type=y' $at/echo
t -T file $at/dir/
t -T file $at/other
echo piped | t -T - $at/echo
echo piped | t -d @- $at/echo
t -X DELETE $at/echo
t -X PATCH -d x $at/echo
head -c 200000 /dev/zero | tr '\0' x > many
t --data-binary @many $at/echo
echo "-- headers"
t -H 'X-A: b' -H 'Accept: text/html' -H 'Empty;' -H 'Host: other' $at/text
t -H 'Accept:' $at/text
t -A me -e http://from/ $at/text
t -u me:secret $at/text
t http://you:p%40ss@127.0.0.1:17021/text
t --oauth2-bearer abc $at/text
t -r 4-6 $at/range
t -H 'Content-Type: x/y' -d a $at/echo
echo "-- one thing leads to another"
t $at/to
t -L $at/to
t -iL $at/to
t -IL $at/to
t -L -d x=1 $at/see
t -L -d x=1 $at/to
t -L -d x=1 $at/same
t -L -X PUT -d x=1 $at/to
t -L --max-redirs 3 $at/round
t -L $at/nowhere
t -L -u me:secret -H 'Cookie: k=v' $at/to
t -L -u me:secret -H 'Cookie: k=v' -H 'Authorization: mine' $at/away
t -L --location-trusted -u me:secret $at/away
echo "-- going on"
printf 'one\ntwo\n' > half
t -C - -o half $at/range; cat half
t -C - -o half $at/range; cat half
t -C 20 $at/range
printf 'one' > half
t -C - -o half $at/file; cat half
echo "-- cookies"
t -b 'x=1; y=2' $at/text
t -c jar $at/cookie; grep -c 127.0.0.1 jar
t -b jar $at/text
t -b jar $at/other
t -b none -L $at/cookie $at/text
echo "-- packed"
t $at/gzip -o packed; gzip -dc packed
t --compressed $at/gzip
t --compressed $at/deflate
t --compressed $at/text
curl -s --compressed $at/badgzip > /dev/null; echo "= $?"; rm log
echo "-- what goes wrong"
t -f $at/missing
t --fail-with-body $at/missing
t -f $at/text
t $at/cut
t $at/cutchunk
t $at/silent
t $at/junk
t http://127.0.0.1:17029/
t foo://127.0.0.1/
t "$at/a b"
t
t --nosuch $at/text
t -m 1 $at/slow
t -o /nosuch/dir/x $at/text
t -d @nosuch $at/echo
t $at/text http://127.0.0.1:17029/ 
t http://127.0.0.1:17029/ $at/text
t --fail-early http://127.0.0.1:17029/ $at/text
echo "-- once more"
t --retry 2 --retry-delay 1 $at/twice
t --retry 1 --retry-delay 1 $at/broken
echo "-- through another one"
t -x 127.0.0.1:17021 http://example.com/echo
t -x http://me:pw@127.0.0.1:17021 'http://example.com:81/echo?x'
http_proxy=$at t http://example.com/echo
http_proxy=$at no_proxy=example.org,127.0.0.1 t $at/echo
t -x 127.0.0.1:17021 --noproxy 127.0.0.1 $at/echo
t --resolve example.com:17021:127.0.0.1 http://example.com:17021/echo
echo "-- what -w tells"
t -o /dev/null -w '%{http_code} %{response_code} %{size_download} %{size_header} %{url_effective} %{num_redirects} [%{content_type}] [%{redirect_url}] %{method} %{http_version} %{remote_ip} %{remote_port} %{scheme} %{exitcode} %{num_connects} %% %header{location}\n\t.\n' $at/to
t -L -o b1 -w '%{http_code} %{num_redirects} %{num_connects} %{filename_effective} %{size_download}\n' $at/to
t -w '%{http_code} %{exitcode}\n' http://127.0.0.1:17029/
t -d abc -w '%{size_upload} %{method}\n' $at/echo
t -D heads -o /dev/null $at/to; cat heads
t -D - $at/echo
curl -s $at/end; wait
