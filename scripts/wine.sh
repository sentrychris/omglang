#!/bin/bash
# Run a program for Windows on Linux: scripts/wine.sh PROGRAM.exe [args]
#   apt-get install -y --no-install-recommends wine64 wine gcc-mingw-w64-x86-64
# With the environment of some containers Wine ends with "free(): invalid pointer", so it gets an empty one.
#   bin/omg --build f.omg f.exe --target windows-x64                       machine code
#   bin/omg --emit-c f.omg f.c; x86_64-w64-mingw32-gcc -O0 -w -o f.exe f.c -static -lm -lws2_32     through C
# What it prints has \r at the ends of lines for some programs. T=100 is a time limit in seconds (60).
# It is no real Windows: say "under Wine", and ask for a real one as well (scripts/try.sh --on windows).
exec env -i HOME="${WINEHOME:-/tmp/winehome}" PATH=/usr/bin:/bin WINEPREFIX="${WINEPREFIX:-/tmp/wineprefix}" \
    WINEDEBUG=-all WINELOADER=/usr/lib/wine/wine64 timeout "${T:-60}" /usr/lib/wine/wine64 "$@"
