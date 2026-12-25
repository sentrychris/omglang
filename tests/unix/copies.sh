# Whose copies are whose: what cp and mv must not lose or give away.
# "$far" is on another disk where the machine has one (/dev/shm); what is
# printed has to be the same without.
# Everything here is made here. These are not ours yet, or never will be:
for c in chmod mkfifo mktemp; do eval "$c() { /usr/bin/$c \"\$@\"; }"; done
t() { "$@"; echo "= $?"; }
rights() { for f in "$@"; do echo "$f $(stat_of "$f")"; done; }
stat_of() { ls -ld "$1" | { read -r mode _; echo "$mode"; }; }
far=$(mktemp -d /dev/shm/unix.XXXXXX) || { mkdir far; far=$PWD/far; }

echo "-- a private file stays private"
umask 022
echo > copies-began
echo secret > private; chmod 600 private
echo all > open; chmod 666 open
echo group > group; chmod 640 group
printf '#!/bin/sh\n' > run; chmod 755 run
for f in private open group run; do t cp $f copy-of-$f; done
rights copy-of-*
umask 077
t cp open hidden; t cp run hidden-run
rights hidden hidden-run
umask 022
t cp -p open kept
rights kept
echo "-- one that is there keeps its own rights"
echo old > there; chmod 604 there
t cp private there
rights there; cat there
echo "-- folders"
mkdir box box/shut; echo x > box/shut/x; chmod 640 box/shut/x; chmod 700 box/shut
t cp -r box box2; t cp -a box box3
rights box2 box2/shut box2/shut/x box3/shut/x
echo "-- while it is made nobody else can read it"
mkfifo pipe
(cat pipe > /dev/null) & cp private sofar; rights sofar
echo x > pipe; wait

echo "-- a file is not lost to itself"
echo same > one; ln one two 2> /dev/null || cp one two; ln -s one three
cp one one; echo "= $?"; cat one
cp one three; echo "= $?"; cat one
cp three one; echo "= $?"; cat one
echo "-- links"
ln -s nowhere dangling
cp one dangling; echo "= $?"; ls
mkdir else; ln -s ../else box/door; mkdir from from/door; echo bad > from/door/file
cp -r from/. box; echo "= $?"; ls else
mkdir -p round/inner; ln -s round/inner shortcut; echo r > round/r
cp -r round shortcut/again; echo "= $?"; ls round/inner/again/inner/again 2> /dev/null | head -n 3

echo "-- to another disk"
echo precious > "$far/other"; ln -s other "$far/link"; echo new > n
t mv n "$far/link"
cat "$far/other" "$far/link"; readlink "$far/link"; ls n
mkdir "$far/full" full; echo old > "$far/full/x"; echo new > full/x
t mv -T full "$far/full"
cat "$far/full/x" full/x
mkdir "$far/empty"; t mv -T full "$far/empty"
cat "$far/empty/x"; ls full
chmod 600 private; touch -d "2001-02-03 04:05:06" private; ln -s private to-private
mkdir tree tree/deep; mv private to-private tree/deep; chmod 750 tree/deep
t mv tree "$far"
(cd "$far"; ls -A . tree/deep); readlink "$far/tree/deep/to-private"; ls tree
(cd "$far/tree"; rights deep deep/private)
[ "$far/tree/deep/private" -ot copies-began ] && echo "it kept its time"
ln -s nowhere "$far/dangling"; echo n > n
mv -n n "$far/dangling"; readlink "$far/dangling"
t mv n "$far/dangling"; cat "$far/dangling"
rm -r "$far"; ls "$far" 2> /dev/null || echo "nothing is left"
