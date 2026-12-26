# many.sh SEED COUNT: random webs of modules in both browsers
export NODE_PATH=$(npm root -g); cd /tmp/w/mod; node tool/gen.js $1 $2 p; U=http://127.0.0.1:8770; rm -rf out; mkdir out
node tool/chrmany.js $U $2 & 
seq 0 $(($2-1)) | env -u http_proxy -u HTTP_PROXY -u https_proxy -u HTTPS_PROXY -u all_proxy -u ALL_PROXY xargs -P 4 -I{} sh -c "/tmp/w/svg/browser --console --dump --wait 1300 --size 900x700 $U/g{}.html 2>&1 | sed '/^<html>/,\$d' | grep -v '^Could not load\|^    at' > out/{}.b"; wait
bad=0; for i in $(seq 0 $(($2-1))); do sed -i "s/an export named .*/an export/" out/$i.a out/$i.b; cmp -s out/$i.a out/$i.b || { bad=$((bad+1)); echo "== $i"; diff out/$i.a out/$i.b | head -${3:-6}; }; done; echo "$bad of $2 differ"
