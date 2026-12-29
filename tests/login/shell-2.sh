# What ada does in a terminal: the commands admin and passwd. Her password
# is "Difference" by now (shell-1.txt).
echo "--- the program, its arguments, its environment and its exit code"
typist "Password of ada: " Difference -- admin /bin/sh -c 'echo "$USER ${HOME##*/} $TERM ${OMG_LOGIN-none} ${XDG_RUNTIME_DIR-none} ${DISPLAY:+windows} [$1]"; exit 7' x "two  words"
typist "Password of ada: " Difference "Password of ada: " Difference -- \
    /bin/sh -c 'admin /bin/sh -c "exit 7"; echo "it ended with $?"; admin /nowhere/x; echo "and with $?"'
echo "--- a wrong password"
typist "Password of ada: " engine -- admin /bin/echo no
sleep 0.6
echo "--- typing, Ctrl+C and another size"
typist "Password of ada: " Difference "ready" hello "got hello" SIZE "size 30 100" "^C" "interrupted" "" -- \
    admin /bin/bash --norc -c 'stty size; trap "echo interrupted; read x; exit" INT; echo ready; read x; trap "echo size \$(stty size)" WINCH; echo "got $x"; while :; do sleep 0.05; done'
echo "--- much at once"
typist "Password of ada: " Difference -- admin /bin/sh -c 'seq 1 30000 | cksum; seq 1 30000' | awk 'NR < 3; { n++ } END { print n, $0 }'
echo "--- without a terminal"
admin /bin/echo no < /dev/null
echo "--- a new password"
typist "now: " Difference "New" engine "more" engine2 -- passwd
typist "now: " Difference "New" engine "more" engine -- passwd
typist "now: " engine "New" Difference "more" Difference -- passwd
echo "--- the passwords that programs keep are open, and open with the new password"
omg-keys
omg-keys close
sleep 0.3
typist "Password: " engine -- omg-keys open
typist "Password: " Difference -- omg-keys open
omg-keys close
echo "--- the same for a program with a window, with pipes"
piped Difference
sleep 0.3
cat "$HOME/../../root/told"
