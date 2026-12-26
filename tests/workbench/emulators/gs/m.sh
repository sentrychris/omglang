#!/bin/bash
# m.sh KINDS COUNT SEED [SHOW] [BIN]: random notes on ours and on mGBA; p q w n are the channels, a all of them
cd /tmp/w/gs; for k in $(echo $1 | grep -o .); do ( python3 -I gen.py $k $2 $3 $k.gba; ../refgb $k.gba $(($2*61+5)) --audio $k.ref >/dev/null 2>&1; ${5:-../run18} $k.gba $(($2*61+5)) --raw --audio $k.our >/dev/null 2>&1; python3 -I cmp.py $2 $k ${4:-8} > $k.txt ) & done; wait; for k in $(echo $1 | grep -o .); do echo "$k: $(cat $k.txt)"; done
