# extras: tree, time, killall, cal, groups, nproc, logname, which GNU's
# coreutils do not have or which say something else on every computer. The
# answers are those of Debian's packages tree 2.1.1, time 1.9, psmisc 23.7 and
# ncal 12.1.8.
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
time=$(which time)
echo "-- tree"
mkdir -p top/b/deep/deeper top/a top/.hidden top/empty
echo 12345 > top/b/one; : > top/b/deep/two; echo x > top/a/z; echo x > top/a/y; echo x > top/.hidden/h; echo x > top/B; echo x > top/file
chmod 755 top/B; ln -s b/one top/link; ln -s nowhere top/broken; ln -s b top/dir
t tree top
t tree -a top
t tree -d top
t tree -L 1 top
t tree -L 2 -a top
t tree -f top/b
t tree -F top
t tree -F -a -L 2 top
t tree --noreport top/a
t tree top/a top/b
t tree top/empty
t tree top/nothing
(cd top/a && tree)
t tree -L 0 top 2> /dev/null
t tree top/a top/nothing
t tree -s -L 1 top/b/deep/.. | grep one
t tree -h top/a | tail -n 5
echo "-- time"
"$time" -p true 2>&1 | sed 's/[0-9]/0/g'
"$time" -p sleep 0.2 2>&1 | sed -n 's/^real \(0\.[2-9]\|[1-9]\).*/a fifth of a second/p'
"$time" -p false 2> /dev/null; echo "= $?"
"$time" -p sh -c 'exit 7' 2> /dev/null; echo "= $?"
"$time" -p -o said echo hello; echo "= $?"; sed 's/[0-9]/0/g' said
"$time" -p -a -o said true; wc -l < said
"$time" -p ./nothing 2> /dev/null; echo "= $?"
echo "-- killall"
cp "$(which sleep)" ./nap$$
./nap$$ 71 & a=$!
./nap$$ 72 & b=$!
# Waits until something is so: a busy machine may need a moment for it.
soon() { tries=0; until "$@" 2> /dev/null; do [ $tries -lt 200 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
called() { [ "$(cat /proc/$1/comm)" = nap$$ ]; }
soon called $a; soon called $b
killall -0 nap$$; echo "= $?"
killall nap$$; echo "= $?"
wait $a 2> /dev/null; echo "= $?"
wait $b 2> /dev/null; echo "= $?"
killall nap$$; echo "= $?"
killall -q nap$$; echo "= $?"
./nap$$ 73 & a=$!
soon called $a
killall -KILL nap$$; wait $a 2> /dev/null; echo "= $?"
echo "-- cal"
for when in "2 2024" "2 2023" "1 2000" "12 1999" "8 2026"; do cal $when | sed 's/ *$//'; done
echo "-- groups, nproc, logname"
[ "$(groups)" = "$(id -Gn)" ]; echo "= $?"
groups root
groups nobodyatall; echo "= $?"
[ "$(nproc)" -ge 1 ]; echo "= $?"
[ "$(nproc --ignore=1000)" -eq 1 ]; echo "= $?"
