cd /tmp/w; S=$(ls refs/sb/Core/*.c | grep -v "workboy\|debugger\|symbol\|cheat\|sm83_disass\|rewind")
gcc -O3 -march=native -w -DGB_INTERNAL -std=gnu11 -D_GNU_SOURCE -DGB_VERSION='"x"' -DGB_COPYRIGHT_YEAR='"x"' -DGB_DISABLE_TIMEKEEPING -DGB_DISABLE_REWIND -DGB_DISABLE_DEBUGGER -DGB_DISABLE_CHEATS -DGB_DISABLE_CHEAT_SEARCH -I refs/sb -o ${2:-refsb} ${1:-cf/ref.c} $S -lm
