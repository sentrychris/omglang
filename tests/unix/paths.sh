# basename, dirname, rmdir, touch.
t() { echo "\$ $*"; "$@"; echo "= $?"; }
echo "-- basename and dirname"
for path in /usr/lib usr / // . .. /usr/ usr/ /usr//lib// a/b/c /a "" "a b/c d" ./x x/. ; do
    echo "'$path' $(basename "$path") $(dirname "$path")"
done
t basename a/file.txt .txt
t basename file.txt file.txt
t basename a/b/ b
t basename -s .c a/x.c y.c z.h
t basename -a a/x.c /y
t basename a b c
t basename
t dirname a/b c/d/ e
t dirname
echo "-- rmdir"
t mkdir -p a/b/c e full/x
t rmdir e
t rmdir full
t rmdir nosuch
t rmdir -p a/b/c
t ls
t rmdir --ignore-fail-on-non-empty full
t rmdir -v full/x full
t touch file
t rmdir file
echo "-- touch"
t touch file new
t touch -c nosuch
t ls
t touch nosuch/x
day() { ls -l "$@" | while read -r _ _ _ _ _ a b c name; do echo "$a $b $c $name"; done; }
t touch -d 2001-02-03 file
t touch -d "2002-03-04 05:06:07" new
t touch -t 199912312359.59 old
t touch -t 7001020304 early
t touch -d @1000000000 billion
t touch -d @-1 before
t touch -r file like
t touch -d "2010-01-01 00:30 +0100" zone
t touch -d nonsense file
t touch -t 13 file
t touch -d 2001-02-30 file
t touch -r nosuch file
day file new old early billion before like zone
t ls -t
t ls -tr
mkdir dir
touch -d 2005-05-05 dir/in
touch -d 2004-04-04 dir
echo "-- cp keeps times with -p"
t cp -p file kept
t cp -a dir dir2
t cp -r dir dir3
day kept
day -d dir dir2
day dir2
[ dir3 -nt dir ] && echo new
t touch
