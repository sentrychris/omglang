S=$(ls /tmp/w/refs/sb/Core/*.c | grep -v "workboy\|debugger\|symbol\|cheat\|sm83_disass\|rewind"); cd /tmp/w/sg
gcc -O2 -w -DDONE=0x17c -DGB_INTERNAL -std=gnu11 -D_GNU_SOURCE -DGB_VERSION='"x"' -DGB_COPYRIGHT_YEAR='"x"' -DGB_DISABLE_TIMEKEEPING -DGB_DISABLE_REWIND -DGB_DISABLE_DEBUGGER -DGB_DISABLE_CHEATS -DGB_DISABLE_CHEAT_SEARCH -I /tmp/w/refs/sb -o ref3 ref3.c $S -lm
