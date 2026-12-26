#!/bin/bash
# t.sh NAME ROM...: put cpu_run in, build, ARM count
cd /tmp/w; n=$1; shift
${BLD:-./buildn16.sh} $n && ./mkarm.sh $n && ./arm.sh $n ${@:-gerbil-space-program goldengba}
