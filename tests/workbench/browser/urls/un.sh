cd /tmp/w/idl; node /tmp/w/urls/un.js $1 $2; timeout 60 /tmp/w/svg/browser --console --dump --wait 1500 "file:///tmp/w/urls/ug.html#$1,$2" 2>&1 | sed '/^<!DOCTYPE/,$d;/^<html>/,$d' > qb.txt
python3 /tmp/w/post/dif.py ${3:-12}
