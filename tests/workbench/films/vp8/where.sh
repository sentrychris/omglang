#!/bin/bash
# where.sh FILE DECODER
ffmpeg -nostdin -y -v error -c:v $2 -i $1 -autoscale 0 -fps_mode passthrough -f rawvideo /tmp/vpx/raw.yuv
/tmp/w/vpx/bin/omg /tmp/vpx/where.omg $1 /tmp/vpx/raw.yuv | cut -c1-${W:-560}
