# log.sh PAGE: console, and what the server hears
cd /tmp/w/mod; export NODE_PATH=$(npm root -g); U=http://127.0.0.1:8770; C="curl -s --noproxy * $U/log"; $C >/dev/null
node tool/chr.js $U/$1 | sort > a.txt; $C | grep -v favicon | sort > la.txt
env -u http_proxy -u HTTP_PROXY -u https_proxy -u HTTPS_PROXY -u all_proxy -u ALL_PROXY /tmp/w/svg/browser --console --dump --wait 1000 --size 900x700 $U/$1 2>&1 | sed '/^<html>/,$d' | grep -v '^Could not load\|^Failed to load module' |sort > b.txt; $C | sort > lb.txt
diff a.txt b.txt && echo same console; diff la.txt lb.txt && echo same requests; wc -l < la.txt
