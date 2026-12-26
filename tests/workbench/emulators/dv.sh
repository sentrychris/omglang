#!/bin/bash
# dv.sh ROM FRAMES [N]: first instruction that differs from SameBoy
r=/tmp/roms/hbgb/$1.gb; [ -f "$r" ] || r=$1; q=/tmp/w/dv/$$; mkfifo $q.a $q.b
/tmp/w/dvours "$r" $2 --play --raw --dv $q.a >/dev/null 2>&1 & /tmp/w/refdv "$r" $2 --play $q.b >/dev/null 2>&1 &
timeout 60 /tmp/w/dvcmp $q.a $q.b ${3:-3}; rm $q.a $q.b
