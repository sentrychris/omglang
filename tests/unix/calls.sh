# sync, truncate, link, mkfifo, nice and renice, and what else needs the same
# calls of the system: second names in ln, cp and tar, the time of the last
# read, programs that become others.

# When files were read and written. A system that does not keep when they were
# read (OMG OS) says the moment of the last change for it, which is today.
times() { stat -c '%x %y' "$@" | sed "s/^$(date -u +%Y)-[^ ]* [^ ]* [^ ]*/today/"; }
t() { echo "\$ $*"; "$@"; echo "= $?"; }
sizes() { stat -c '%n %s' "$@"; }
same() { [ "$(stat -c '%d:%i' "$1")" = "$(stat -c '%d:%i' "$2")" ] && echo "$1 and $2 are one" || echo "$1 and $2 are two"; }
echo "-- truncate"
printf 0123456789 > a
t truncate -s 4 a
cat a; echo
t truncate -s 6 a
od -c a
for s in +1 -2 '<3' '>5' '/4' '%4' '%4' +1K -1k 1KB '>1KiB' 0 -5 ' + 3' +0; do
    t truncate -s "$s" a
    sizes a
done
printf 123 > b
t truncate -r b a
sizes a
t truncate -r b -s +10 a
sizes a
t truncate --reference=b --size=%2 a new
sizes a new
t truncate -c -s 1 nosuch
ls nosuch
t truncate -s 1 nosuch/x
t truncate -s 1M sparse
stat -c '%s %b' sparse
t truncate a
t truncate -s x a
t truncate -s '' a
t truncate -s /0 a
t truncate -s 99999999999E a
t truncate -s 1
t truncate -r b -s 5 a
t truncate -o a
t truncate -r nosuch a
mkdir dir
t truncate -s 0 dir
sizes a b new
echo "-- sync"
t sync
t sync a b
t sync -d a
t sync --data dir
t sync -f a
t sync nosuch a
t sync -d
t sync -d -f a
t dd if=b of=c conv=fsync status=none
t cmp b c
t dd if=b of=c conv=fdatasync,notrunc seek=1 bs=1 status=none
cat c; echo
echo "-- link"
t link b b2
same b b2
t link b b2
t link b
t link
t link b c d
t link nosuch x
t link dir dir2
ln -s b tob
t link tob tob2
stat -c '%F %h' b tob tob2
echo "-- ln"
t ln b b3
stat -c '%h' b
t ln b b3
t ln -f c b3
same c b3
t ln -v b b4
t ln b c dir
same b dir/b
t ln -t dir a
same a dir/a
t ln dir dir2
t ln nosuch x
t ln tob tob3
t ln -P tob tob4
t ln -L tob tob5
stat -c '%n %F' tob3 tob4 tob5
same b tob5
t ln -f b b2
same b b2
echo n | t ln -i c b2
same b b2
echo y | t ln -i c b2
same c b2
mkdir -p dir/in/er other
t ln -sr b dir/in/er/up
readlink dir/in/er/up
t ln -sr dir/in/er other/er
readlink other/er
t ln -srv dir/in dir/in/self
readlink dir/in/self
t ln -r b x
echo "-- cp"
mkdir from
echo one > from/1
ln from/1 from/2
ln -s 1 from/3
ln from/3 from/4
mkfifo -m 640 from/pipe
touch -d '2001-02-03 04:05:06' -a from/1
touch -d '2002-02-03 04:05:06' -m from/1
touch -h -d '2003-02-03 04:05:06' from/3
t cp -a from to
stat -c '%n %F %h %a' to/*
same to/1 to/2
times to/1
stat -c '%y' to/3
t cp -r from to2
stat -c '%n %F %h' to2/*
t cp -d from/1 from/2 from/3 from/4 other
same other/1 other/2
same other/3 other/4
t cp -l from/1 linked
same from/1 linked
t cp -l from/1 b
t cp -lf from/1 b
same from/1 b
t cp -rl from to3
same from/1 to3/1
same from/3 to3/3
echo old > old
echo new > new
touch -d 2001-02-03 old
t cp -u old new
cat new
t cp -u new old
cat old
echo "-- tar"
t tar cf all.tar from
mkdir x
t tar xf all.tar -C x
stat -c '%n %F %h' x/from/*
same x/from/1 x/from/2
t tar xf all.tar -C x
stat -c '%n %F %h' x/from/*
echo "-- mkfifo"
umask 022
t mkfifo p1 p2
stat -c '%n %F %a' p1 p2
t mkfifo p1 p3
t mkfifo -m 600 p4
t mkfifo -m a=rw p5
t mkfifo --mode=go-r p6
t mkfifo -m 1777 p7
t mkfifo -m x= p7
stat -c '%n %a' p4 p5 p6
t mkfifo
t mkfifo nosuch/p
(echo through the pipe > p1) &
cat p1
wait
rm p1
ls p1
echo "-- touch"
touch file
t touch -a -d '2010-01-02 03:04:05' file
t touch -m -d '2011-01-02 03:04:05' file
times file
t touch -r file file2
times file2
t touch --time=access -t 201201020304.05 file2
times file2
t touch --time=mtime -t 201301020304 file2
times file2
t touch -am -d @5 file2
times file2
t touch --time=never file2
ln -s file2 tofile
t touch -h -d @7 tofile
times tofile file2
t touch -h nosuch
t touch -c nosuch
ls nosuch
ls -lu --time-style=+%Y file2 | cut -d' ' -f6 | sed "s/^$(date -u +%Y)$/today/"
echo "-- nice"
t nice
t nice nice
t nice -n 3 nice
t nice -5 nice
t nice -n 5 nice -n 3 nice
t nice --adjustment=4 nice
t nice -n 100 nice
t nice -n +2 nice
t nice -n 5
t nice -n x true
t nice -n 1 nosuch
t nice -n 1 ./file
t nice -n 1 sh -c 'exit 7'
t nice -n 1 -- sh -c 'kill -9 $$'
sleep 30 &
pid=$!
t renice -n 4 -p $pid | sed "s/$pid/PID/g"
t renice 6 $pid | sed "s/$pid/PID/g"
t renice --relative 2 $pid | sed "s/$pid/PID/g"
t renice 9 -p $pid nosuch | sed "s/$pid/PID/g"
ps -o ni= -p $pid | tr -d ' '
t renice 5 999999999
t renice 5
t renice
t renice x $pid 2>&1 | grep '^='
kill $pid
echo "-- the same process"
for how in env 'nice -n 1' nohup; do
    $how sh -c 'echo $$ > pid' < /dev/null &
    wait $!
    [ "$(cat pid)" = $! ] && echo "$how: one" || echo "$how: two"
done
t env sh -c 'kill -TERM $$'
t env -u HOME sh -c 'echo ${HOME-gone}'
t env -C dir pwd | sed "s:$PWD:HERE:"
t env nosuch
t env ./file
env -i A=1 PATH="$PATH" env | grep -v "^PATH\|^PWD\|^SHLVL\|^_"
