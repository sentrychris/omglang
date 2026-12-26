#!/bin/bash
# all.sh FILM...: several at once, one line for each
cd /tmp/av1/films; mkdir -p out
printf '%s\n' "$@" | xargs -P ${J:-4} -I{} sh -c 'b=$(basename {}); case {} in /*) f={};; *) f=/tmp/av1/films/{};; esac; ./cmp.sh $f > out/$b.txt 2>&1; echo "$b: $(tr "\n" "|" < out/$b.txt | cut -c1-${W:-330})"'
