# nc carries bytes over connections, here between programs on this machine.
try() { tries=0; until "$@"; do [ $tries -lt 100 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
at="127.0.0.1"

echo "-- a file for another machine"
seq 1 200000 > file
nc -l $at 47011 > got < /dev/null & 
try nc -q 0 $at 47011 < file; echo "= $?"
wait $!; echo "= $?"
cmp got file && echo "the same"

echo "-- both have something to say"
printf 'question\n' > question; printf 'answer\n' > answer
nc -l $at 47012 > got < answer &
try nc -q 1 $at 47012 < question; echo "= $?"
wait $!; cat got

echo "-- one after the other"
nc -l -k $at 47013 > got < /dev/null &
many=$!
try nc -z $at 47013; echo "= $?"
for word in one two three; do echo $word | nc -q 0 $at 47013; done
try grep -q three got; cat got
echo "-- is a port open?"
nc -z $at 47013; echo "= $?"
nc -z $at 47014; echo "= $?"
nc -z $at 47012-47014; echo "= $?"
nc $at 47014 < /dev/null; echo "= $?"
echo "-- lines that end as in the network"
nc -l $at 47015 > lines < /dev/null &
printf 'GET /\nHost: x\r\n\n' > request
try nc -C -q 0 $at 47015 < request
wait $!; od -An -c lines
echo "-- nothing for a second"
nc -w 1 $at 47013 < /dev/null; echo "= $?"
echo "-- without what is typed"
echo no | nc -d -w 1 $at 47013; echo "= $?"
kill $many; wait $many 2> /dev/null

echo "-- a socket that is a file"
nc -l -U ./here > got < answer &
try nc -q 1 -U ./here < question; echo "= $?"
wait $!; cat got

echo "-- mistakes"
nc; echo "= $?"
nc $at; echo "= $?"
nc $at 99999; echo "= $?"
nc $at nosuchservice; echo "= $?"
nc -l; echo "= $?"
nc -k $at 47013; echo "= $?"
nc -Y $at 47013; echo "= $?"
