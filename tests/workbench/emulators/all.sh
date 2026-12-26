#!/bin/bash
# build, sweep, compare
cd /tmp/w; ./buildc.sh run2 && ./sweep.sh ./run2 out2 600 60 200 400 600; python3 cmp.py out2 refout 60,200,400,600 ${1:-30}
