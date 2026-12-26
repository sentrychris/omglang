# sorted.sh PAGE...: the console of each page, order aside
export NODE_PATH=$(npm root -g); cd /tmp/w/mod; mkdir -p so; U=http://127.0.0.1:8770
for n in "$@"; do (node tool/chr.js $U/$n | grep -v "^Refused\|^Executing\|^Loading\|violates the following\|^Failed" | sort > so/$n.a) & (env -u http_proxy -u HTTP_PROXY -u https_proxy -u HTTPS_PROXY -u all_proxy -u ALL_PROXY /tmp/w/svg/browser --console --dump --wait 1000 --size 900x700 $U/$n 2>&1 | sed '/^<html>/,$d' | grep -v '^Could not load\|^Failed to load module\|^The rules of this\|^    at' |sort > so/$n.b) & done; wait
for n in "$@"; do diff so/$n.a so/$n.b > so/d && echo "$n same $(wc -l < so/$n.a)" || { echo "$n differs"; cat so/d; }; done
