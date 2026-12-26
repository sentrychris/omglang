# win.sh SCRIPT [PORT]: a user at a window, with the servers of the tests
cd /tmp/w/psl; p=${2:-18600}; t=/tmp/w/lg/dk$p; rm -rf $t; mkdir -p $t/home $t/run
sed -e "s|START|/tmp/w/svg/browser|" -e "s|SITE|localhost:$p|g" $1 > $t/script
/tmp/w/mod/server $p > $t/server.txt 2>&1 & s=$!
sleep 0.3
timeout 45 env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY -u XDG_DATA_HOME HOME=$t/home XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere XDG_RUNTIME_DIR=$t/run OMG_FONTS=$PWD/tools/draw/fonts /tmp/w/memo/desk --size 1100x760 --script $t/script 2>&1 | grep -v '^DISPLAY='
curl -s -m 3 --noproxy '*' http://127.0.0.1:$p/heard; kill $s
