# signals: sending them, passing them on, and telling how a program ended
echo "-- timeout sends any of them"
# On a slow machine the signal can come before the shell has its traps: then
# there is no file `ready`, and it gets more time. (Where INT is ignored, as in
# what a shell starts with &, no trap can change that, and the loop ends alone.)
for s in HUP INT QUIT USR1 USR2 ALRM 1 SIGUSR2 12; do
    for time in 0.2 1 5 20; do
        rm -f ready
        timeout -s $s $time sh -c "n=0; k=0; trap 'echo HUP; n=1' HUP; trap 'echo INT; n=1' INT; trap 'echo QUIT; n=1' QUIT; trap 'echo USR1; n=1' USR1
            trap 'echo USR2; n=1' USR2; trap 'echo ALRM; exit 3' ALRM; echo > ready; while [ \$n = 0 ] && [ \$k -lt 500 ]; do sleep 0.02; k=\$((k+1)); done; exit 5" > out 2> /dev/null
        code=$?
        [ -s ready ] && break
    done
    cat out; echo "$s: $code"
done
for time in 0.2 1 5 20; do
    rm -f ready
    timeout --preserve-status -s USR1 $time sh -c 'trap "exit 9" USR1; echo > ready; while :; do sleep 0.02; done' 2> /dev/null
    code=$?
    [ -s ready ] && break
done
echo "= $code"; rm -f ready out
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
    sh -c 'trap "echo usr2; exit 5" USR2; echo > ready; while :; do sleep 0.02; done' > out &
    until [ -s ready ]; do sleep 0.01; done
    sig $how $!; wait $!; code=$?
    cat out; echo "$how: $code"
done
rm -f out
echo "-- xargs tells them from numbers"
echo a | xargs sh -c 'exit 130'; echo "= $?"
echo a | xargs sh -c 'exit 143'; echo "= $?"
echo a | xargs sh -c 'kill -TERM $$'; echo "= $?"
echo a | xargs sh -c 'kill -9 $$'; echo "= $?"
echo a b c d e f g h | xargs -n 1 -P 3 sh -c 'sleep 0.0$(( $(printf %d "'"'"'$0") % 3 ))'; echo "= $?"
echo a b c d e f | xargs -n 1 -P 3 echo | sort
