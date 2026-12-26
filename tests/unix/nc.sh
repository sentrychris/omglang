# nc carries bytes over connections, here between programs on this machine.
# The ports here, and of curl, wget and host, are below 32768: those above are given
# to connections of any program, and nobody can listen there until a minute after.
try() { tries=0; until "$@"; do [ $tries -lt 100 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
at="127.0.0.1"

echo "-- a file for another machine"
seq 1 200000 > file
nc -l $at 17011 > got < /dev/null & 
try nc -q 0 $at 17011 < file; echo "= $?"
wait $!; echo "= $?"
cmp got file && echo "the same"

echo "-- both have something to say"
printf 'question\n' > question; printf 'answer\n' > answer
nc -l $at 17012 > got < answer &
try nc -q 1 $at 17012 < question; echo "= $?"
wait $!; cat got

echo "-- one after the other"
nc -l -k $at 17013 > got < /dev/null &
many=$!
try nc -z $at 17013; echo "= $?"
for word in one two three; do echo $word | nc -q 0 $at 17013; done
try grep -q three got; cat got
echo "-- is a port open?"
nc -z $at 17013; echo "= $?"
nc -z $at 17014; echo "= $?"
nc -z $at 17012-17014; echo "= $?"
nc $at 17014 < /dev/null; echo "= $?"
echo "-- lines that end as in the network"
nc -l $at 17015 > lines < /dev/null &
printf 'GET /\nHost: x\r\n\n' > request
try nc -C -q 0 $at 17015 < request
wait $!; od -An -c lines
echo "-- nothing for a second"
nc -w 1 $at 17013 < /dev/null; echo "= $?"
echo "-- without what is typed"
echo no | nc -d -w 1 $at 17013; echo "= $?"
kill $many; wait $many 2> /dev/null

echo "-- a socket that is a file"
nc -l -U ./here > got < answer &
try nc -q 1 -U ./here < question; echo "= $?"
wait $!; cat got

echo "-- the end of what is said"
{ sleep 0.6; echo late; } | nc -l $at 17016 > count &
sleep 0.2; seq 1 1000 | try nc -N $at 17016; echo "= $?"
wait $!; wc -l < count

echo "-- packets, without a connection"
waits() { ss -uln | grep ":$1 " > /dev/null; }
nc -u -l -w 1 $at 17021 > got < answer &
try waits 17021; nc -u -w 1 $at 17021 < question; echo "= $?"
wait $!; echo "= $?"; cat got
nc -u -l -w 1 $at 17022 > got < /dev/null &
seq 1 5000 > file
try waits 17022; nc -u -q 0 $at 17022 < file; echo "= $?"
wait $!; cmp got file && echo "the same"
nc -u -w 2 $at 17023 < question; echo "= $?"
nc -u -z $at 17023; echo "= $?"
nc -u -l -k $at 17024 > got < /dev/null &
many=$!
try waits 17024; nc -u -z $at 17024; echo "= $?"
for word in one two; do echo $word | nc -u -q 0 $at 17024; done
try grep -q two got; tr -d X < got
kill $many; wait $many 2> /dev/null

echo "-- mistakes"
nc; echo "= $?"
nc $at; echo "= $?"
nc $at 99999; echo "= $?"
nc $at nosuchservice; echo "= $?"
nc -l; echo "= $?"
nc -k $at 17013; echo "= $?"
nc -Y $at 17013; echo "= $?"
