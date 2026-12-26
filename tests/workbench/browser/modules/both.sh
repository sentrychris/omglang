# both.sh PAGE...  the console of each page of p/ in Chromium and in ours
export NODE_PATH=$(npm root -g); cd /tmp/w/mod
for n in "$@"; do U=http://127.0.0.1:8770/$n
node tool/chr.js $U > a.txt & 
env -u http_proxy -u HTTP_PROXY -u https_proxy -u HTTPS_PROXY -u all_proxy -u ALL_PROXY /tmp/w/svg/browser --console --dump --wait 1500 --size 900x700 $U 2>&1 | sed '/^<html>/,$d' | grep -v '^Could not load\|^Failed to load module' > b.txt; wait
diff a.txt b.txt > d.txt && echo "$n same ($(wc -l < a.txt) lines)" || { echo "$n differs"; cat d.txt; }; done
