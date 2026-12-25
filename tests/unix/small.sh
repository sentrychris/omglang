# the small ones
t() { echo "\$ $*"; "$@"; echo "= $?"; }
echo "-- seq"
t seq 3
t seq 2 5
t seq 1 3 10
t seq 5 1
t seq 5 -2 1
t seq -3 3
t seq 0.5 0.25 1.5
t seq 1 0.5 3
t seq -w 8 11
t seq -w -2 1
t seq -w 0.5 10 30
t seq -s , 1 4
t seq -s ' - ' 3
t seq 1 1.5
t seq 1.0 3
echo "-- yes"
yes | { read -r a; read -r b; echo "$a$b"; }
yes no way | { read -r a; echo "$a"; }
echo "-- echo, true, false"
at=$(which echo); "$at" one "two  three"; "$at" -n x; echo; "$at"
at=$(which true); "$at" ignored; echo "= $?"
at=$(which false); "$at"; echo "= $?"
echo "-- sleep and kill"
sleep 0.01; echo "= $?"
sleep 0; echo "= $?"
sleep .01s 0.01s; echo "= $?"
sleep x; echo "= $?"
sleep; echo "= $?"
at=$(which kill)
sleep 100 &
"$at" -0 $!; echo "= $?"
"$at" $!; echo "= $?"
wait $!; echo "$?"
sleep 1m &
"$at" -s KILL $!; wait $!; echo "$?"
sleep 1h &
"$at" -9 $!; wait $!; echo "$?"
"$at" -l 15
"$at" -l KILL
echo "-- ps"
sleep 77 &
one=$!
# until it is that program, and no longer the shell that starts it
n=0; until [ "$(cat /proc/$one/comm)" = sleep ] || [ $n -ge 50 ]; do sleep 0.1; n=$((n+1)); done
ps -o pid=,ppid=,args= -p $one | { read -r a b c; [ "$a" = "$one" ] && [ "$b" = "$$" ] && echo "$c"; }
ps -p $one -o comm=
ps -p $one -o pid,comm | { read -r a b; echo "$a $b"; }
"$at" $one
wait $one
ps -p $one -o pid=; echo "= $?"
echo "-- which"
which nosuchprogram; echo "= $?"
which ls nosuchprogram > /dev/null; echo "= $?"
echo "-- uname"
uname
uname -s
uname -m
uname -sm
[ "$(uname -n)" = "$(hostname)" ] && echo the same name
echo "-- id"
[ "$(id -un)" = "$(whoami)" ] && echo the same user
[ "$(id -u)" = "$UID" ] && echo the same number
