#!/bin/sh
python3 /tmp/av1/trace.py; cd /tmp/w/av1; bin/omg /tmp/av1/dumptrace.omg /tmp/av1/films/$1 /tmp/x $2; rm -f /tmp/w/av1/tools/video/av1trace.omg
