#!/bin/bash
# cgb.sh BIN: instructions per frame of GB programs, from callgrind
R=/tmp/roms/gbbundle
one() { valgrind --tool=callgrind --callgrind-out-file=/tmp/w/cgb.$3.a $1 $2 200 --raw >/dev/null 2>&1; valgrind --tool=callgrind --callgrind-out-file=/tmp/w/cgb.$3.b $1 $2 260 --raw >/dev/null 2>&1
A=$(callgrind_annotate /tmp/w/cgb.$3.a | awk '/PROGRAM TOTALS/{gsub(",","",$1);print $1}'); B=$(callgrind_annotate /tmp/w/cgb.$3.b | awk '/PROGRAM TOTALS/{gsub(",","",$1);print $1}'); echo "$3 $(( (B-A)/60 ))"; }
one $1 $R/blargg/cpu_instrs/cpu_instrs.gb cpu & one $1 $R/cgb-acid2/cgb-acid2.gbc acid & 
wait
