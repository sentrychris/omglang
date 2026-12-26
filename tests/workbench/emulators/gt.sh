#!/bin/bash
# gt.sh [filter]: build and run the GB collections
cd /tmp/w; ./buildc.sh gbt /tmp/w/gb/gbt.omg | grep core.omg | grep -v gba_core; python3 -I py/gbt.py ./gbt $1
