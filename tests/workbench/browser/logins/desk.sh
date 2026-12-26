cd /tmp/w/psl; t=/tmp/w/lg/dk; rm -rf $t; mkdir -p $t/home $t/run; sed -e "s|START|/tmp/w/svg/browser|" $1 > $t/script
timeout 40 env -u http_proxy -u https_proxy -u XDG_DATA_HOME HOME=$t/home XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere XDG_RUNTIME_DIR=$t/run OMG_FONTS=$PWD/tools/draw/fonts /tmp/w/memo/desk --size 1100x760 --script $t/script 2>&1 | grep -v '^DISPLAY='
curl -s --noproxy '*' http://127.0.0.1:8790/log
