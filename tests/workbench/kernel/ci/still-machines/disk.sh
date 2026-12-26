#!/bin/bash
# disk.sh TREE INSIDE OUT: the disk of tests/os-system.sh of TREE with INSIDE as its script
cd "$1"; W="$3.d"; mkdir -p "$W/songs" "$W/silence"; O=$PWD/bin/omg
b() { $O --build "$1" "$W/$2" > /dev/null; }
b tests/sound/pattern.omg pattern & b tests/music/pattern.omg parts & b tools/unix/sleep.omg sleep & b tests/os-system/as.omg as & b tests/desktop/hang.omg hang & wait
"$W/parts" "$W/songs" 20000 500 39500 > /dev/null; "$W/parts" "$W/silence" -60 -60 -60 > /dev/null
$O tools/os/build_system.omg --omg "$O" --add "$W/pattern=check/pattern" --add "$W/songs=check/songs" --add "$W/silence=check/silence" --add "$W/sleep=check/sleep-long" --add "$W/as=check/as" --add "$W/hang=check/hang" --add "$2=check/inside.sh" --add tests/unix/files.sh=check/files.sh --add tests/os-system/check.toml=etc/services/check.toml --add tests/os-system/desktop.toml=etc/services/desktop.toml "$3" 2>&1 | tail -1
