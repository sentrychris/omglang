export NODE_PATH=$(npm root -g); cd /tmp/w/idl
node tool/con.js $(realpath /tmp/w/inn/$1.html) ${2:-1000} > /tmp/w/inn/$1.a &
timeout 60 /tmp/w/svg/browser --console --dump --wait ${3:-1000} /tmp/w/inn/$1.html 2>&1 | sed '/^<!DOCTYPE/,$d;/^<html>/,$d' > /tmp/w/inn/$1.b
wait; diff /tmp/w/inn/$1.a /tmp/w/inn/$1.b | head -${4:-40}
