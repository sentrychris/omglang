# two.sh NAME [MS]: like post/two.sh, but in files of its own, so that several can run at once
export NODE_PATH=$(npm root -g); cd /tmp/w/idl
node tool/con.js $(realpath /tmp/w/rx/$1.html) ${2:-1800} > /tmp/w/rx/$1.a &
timeout 60 /tmp/w/svg/browser --console --dump --wait ${3:-3000} /tmp/w/rx/$1.html 2>&1 | sed '/^<!DOCTYPE/,$d;/^<html>/,$d' > /tmp/w/rx/$1.b
wait; python3 /tmp/w/rx/dif.py $1 ${4:-20}
