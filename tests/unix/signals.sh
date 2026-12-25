# signals: sending them, passing them on, and telling how a program ended
echo "-- timeout sends any of them"
for s in HUP INT QUIT USR1 USR2 ALRM 1 SIGUSR2 12; do
    timeout -s $s 0.2 sh -c "trap 'echo HUP' HUP; trap 'echo INT' INT; trap 'echo QUIT' QUIT; trap 'echo USR1' USR1
        trap 'echo USR2' USR2; trap 'echo ALRM; exit 3' ALRM; n=0; while [ \$n -lt 40 ]; do sleep 0.02; n=\$((n+1)); done; exit 5"
    echo "$s: $?"
done
timeout --preserve-status -s USR1 0.2 sh -c 'trap "exit 9" USR1; while :; do sleep 0.02; done'; echo "= $?"
timeout -s NOSUCH 1 true; echo "= $?"
echo "-- how the program ended"
for s in HUP USR1 TERM KILL SEGV; do
    timeout 5 sh -c "kill -$s \$\$"; echo "timeout $s: $?"
    env sh -c "kill -$s \$\$"; echo "env $s: $?"
    nohup sh -c "kill -$s \$\$"; echo "nohup $s: $?"
done
echo "-- signals are passed on"
for c in env nohup; do
    rm -f ready
    $c sh -c 'trap "echo usr1; exit 4" USR1; echo > ready; while :; do sleep 0.02; done' &
    until [ -s ready ]; do sleep 0.01; done
    kill -USR1 $!; wait $!; echo "$c: $?"
done
rm -f ready
timeout 5 sh -c 'trap "echo term; exit 6" TERM; echo > ready; while :; do sleep 0.02; done' &
until [ -s ready ]; do sleep 0.01; done
kill $!; wait $!; echo "= $?"
echo "-- nohup"
nohup; echo "= $?"
nohup nosuchprogram; echo "= $?"
nohup /; echo "= $?"
nohup echo out; echo "= $?"
echo in | nohup cat; echo "= $?"
nohup sh -c 'kill -HUP $$; echo still here; exit 3'; echo "= $?"
ls
echo "-- kill"
sig() { env kill "$@"; echo "= $?"; }
sig -l 15
sig -l 1
sig -l TERM
sig -l KILL
sig -s NOSUCH $$
sig -NOSUCH $$
sig -0 $$
sig
for how in "-USR2" "-s USR2" "-SIGUSR2" "-12" "-s 12"; do
    rm -f ready
    sh -c 'trap "echo usr2; exit 5" USR2; echo > ready; while :; do sleep 0.02; done' &
    until [ -s ready ]; do sleep 0.01; done
    sig $how $!; wait $!; echo "$how: $?"
done
echo "-- xargs tells them from numbers"
echo a | xargs sh -c 'exit 130'; echo "= $?"
echo a | xargs sh -c 'exit 143'; echo "= $?"
echo a | xargs sh -c 'kill -TERM $$'; echo "= $?"
echo a | xargs sh -c 'kill -9 $$'; echo "= $?"
echo a b c d e f g h | xargs -n 1 -P 3 sh -c 'sleep 0.0$(( $(printf %d "'"'"'$0") % 3 ))'; echo "= $?"
echo a b c d e f | xargs -n 1 -P 3 echo | sort
