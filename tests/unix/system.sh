# programs that run others, and the small ones about the system
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
echo "-- timeout"
t timeout 5 true
t timeout 5 false
t timeout 5 sh -c 'exit 7'
t timeout 0.1 sleep 5
t timeout -s KILL 0.1 sleep 5
t timeout --signal=TERM .1s sleep 5
t timeout --preserve-status 0.1 sleep 5
t timeout -k 0.1 1 sh -c 'trap "" TERM; while :; do sleep 0.05; done'
t timeout 0 true
t timeout 5 nosuchprogram
t timeout 5 /
t timeout x true
t timeout 5
t timeout
echo abc | timeout 5 cat
# what the command started ends too
timeout 1 sh -c 'sleep 78 & echo $! > pid; wait'; echo "= $?"
n=0; while kill -0 "$(cat pid)" 2> /dev/null && [ $n -lt 40 ]; do sleep 0.05; n=$((n+1)); done
kill -0 "$(cat pid)" 2> /dev/null; echo "still there: $?"
echo "-- pgrep and pkill"
# a name that no other run of this script has
name=nap$$; big=NAP$$
cp "$(which sleep)" $name
PATH="$PWD:$PATH"
$name 71 & a=$!
$name 72 & b=$!
# Waits until something is so: a busy machine may need a moment for it.
soon() { tries=0; until "$@" 2> /dev/null; do [ $tries -lt 200 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
called() { [ "$(cat /proc/$1/comm)" = $name ]; }
soon called $a; soon called $b
ours() { sed "s/\b$a\b/A/g; s/\b$b\b/B/g; s/$name/NAME/g"; }
pgrep $name | ours; echo "= $?"
pgrep -x $name | ours
pgrep -x ap$$; echo "= $?"
pgrep -c ap$$; echo "= $?"
pgrep -f "$name 7[12]$" | ours
pgrep -f "$name 72" | ours
pgrep -l $name | ours
pgrep -a $name | ours
pgrep -d , $name | ours
pgrep -n $name | ours
pgrep -o $name | ours
pgrep -P $$ $name | ours
pgrep -i $big | ours
pgrep -u nosuchuser x; echo "= $?"
pgrep; echo "= $?"
pgrep -c nosuchprogram; echo "= $?"
pkill -f "$name 71"; echo "= $?"
wait $a; echo "ended with $?"
pkill -KILL -x $name; echo "= $?"
wait $b; echo "ended with $?"
pkill $name; echo "= $?"
pkill -0 nosuchprogram; echo "= $?"
rm $name
echo "-- nproc, tty"
[ "$(nproc)" -ge 1 ]; echo "= $?"
[ "$(nproc --all)" -ge "$(nproc)" ]; echo "= $?"
nproc --ignore=100000
nproc x; echo "= $?"
tty < /dev/null; echo "= $?"
tty -s < /dev/null; echo "= $?"
echo "-- mktemp"
f=$(mktemp); [ -f "$f" ] && [ ! -s "$f" ]; echo "= $?"; stat -c '%a %s' "$f"; rm "$f"
d=$(mktemp -d); stat -c '%a %F' "$d"; rmdir "$d"
f=$(mktemp ./here.XXXXXX); case $f in ./here.??????) echo "right" ;; *) echo "wrong: $f" ;; esac; rm "$f"
f=$(mktemp aXXXb); echo "= $?"; case $f in a???b) echo "right" ;; *) echo "wrong: $f" ;; esac; rm "$f"
f=$(mktemp --suffix=.txt fooXXXX); case $f in foo????.txt) echo "right" ;; *) echo "wrong: $f" ;; esac; rm "$f"
f=$(TMPDIR=$PWD mktemp); case $f in "$PWD"/tmp.??????????) echo "right" ;; *) echo "wrong: $f" ;; esac; rm "$f"
f=$(mktemp -p . barXXX); case $f in ./bar???) echo "right" ;; *) echo "wrong: $f" ;; esac; rm "$f"
f=$(TMPDIR=$PWD mktemp -t bazXXX); case $f in "$PWD"/baz???) echo "right" ;; *) echo "wrong: $f" ;; esac; rm "$f"
f=$(mktemp -u ./dryXXXX); [ -e "$f" ]; echo "= $?"
mktemp fooXX; echo "= $?"
mktemp nodir/fooXXX; echo "= $?"
mktemp -q nodir/fooXXX; echo "= $?"
mktemp a b; echo "= $?"
ls
echo "-- unlink"
echo x > one; t unlink one; t unlink one; mkdir dir; t unlink dir; t unlink; t unlink a b
echo "-- printenv, pwd"
env -i A=1 B='two words' "$(which printenv)"
env -i A=1 B='two words' "$(which printenv)" B A; echo "= $?"
env -i A=1 "$(which printenv)" B; echo "= $?"
env -i A=1 "$(which printenv)" -0 A | od -c
mkdir -p real && ln -s real link && cd link
at=$(which pwd)
"$at" | sed 's/.*\///'
"$at" -L | sed 's/.*\///'
"$at" -P | sed 's/.*\///'
PWD=/nowhere "$at" -L | sed 's/.*\///'
cd ..
echo "-- install"
umask 022
i() { install "$@"; echo "= $?"; }
mkdir inst && cd inst
echo one > a; echo two > b; mkdir d; chmod 600 b
i a here; stat -c '%a %s' here
i -m 644 a b d; stat -c '%n %a %s' d/a d/b
i -m u=rw,go=r a here; stat -c '%a' here
i -d x/y/z w; stat -c '%n %a' x x/y x/y/z w
i -d -m 700 p/q; stat -c '%n %a' p p/q
i -D a deep/er/name; stat -c '%n %a' deep deep/er deep/er/name
i -D -t new/dir a b; ls new/dir
i -t d a; i -T a d; i a nodir/; i missing d; i d here; i a; i; i a b here
ln -s a link; i b link; [ -L link ]; echo "= $?"; cat a
i a a
touch -d 2001-02-03 a; i -p a kept; stat -c '%y' kept
i -v a here2; i -v a here2; i -v -d v1/v2
i -m 4755 a s; stat -c %a s
i -m x a s
i -o $(id -u) -g $(id -g) a o; [ "$(stat -c '%u %g' o)" = "$(id -u) $(id -g)" ]; echo "= $?"
i -o nosuch a o
exec 3< here; i b here; cat <&3
