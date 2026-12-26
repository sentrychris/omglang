#!/bin/bash
# trl.sh MODE FILTER ROM...: the last accesses before the result is printed
M=$1; G=$2; shift 2
for r in "$@"; do [[ $r = /* ]] || r=$PWD/$r; echo "== $(basename $r)"
for f in 1 2 3 4 5; do /tmp/w/tr/tr $M $f $r; done | awk '/W ff40 0 ly 14[0-9]/{exit} {print}' | grep -E "$G" | tail -${N:-6} | cut -c1-90; done
