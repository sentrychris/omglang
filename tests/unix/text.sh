# head, tail, wc, uniq, cut, tr, cmp and tee
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo "line $i"; done > twelve
printf 'one\ntwo\nthree' > open
printf '' > empty
printf 'a\0b\0c\0' > zeros
printf 'h\303\251llo w\303\266rld\n\tx\t y\n\343\200\200wide \346\274\242\n' > utf
printf '\377\376bad\nb\303\n' > bad

echo "-- head"
t head twelve
t head -n 3 twelve
t head -n3 twelve open
t head -3 twelve
t head -n -10 twelve
t head -n -0 open
t head -c 8 twelve
t head -c -70 twelve
t head -c 1K twelve
t head -q -n 1 twelve open
t head -v -n 1 twelve
t head -z -n 2 zeros | tr '\0' '\n'
t head -n 0 twelve
t head -n 1 nofile open
t head -n x twelve
t head -n 1 empty twelve
printf 'in\nput\n' | t head -n 1 - open
# who reads on begins where it ended
{ head -n 2 > /dev/null; cat; } < twelve | head -n 1
{ head -c 9 > /dev/null; cat; } < twelve | head -n 1
{ head -n -3 > /dev/null; cat; } < twelve
{ sed 4q > /dev/null; cat; } < twelve | head -n 1

echo "-- tail"
t tail -n 2 twelve
t tail twelve
t tail -n +11 twelve
t tail -2 twelve
t tail +11 twelve
t tail -c 5 open
t tail -c +10 open
t tail -n 1 open twelve
t tail -q -n 1 open twelve
t tail -v -n 1 open
t tail -z -n 1 zeros | tr '\0' '\n'
t tail -n 0 twelve
t tail -n 5 empty
t tail -n 1 nofile open

cat twelve | t tail -n 2
cat twelve | t tail -c +80
t tail -c 2k twelve

echo "-- tail -f"
# Waits until something is so: a busy machine may need a moment for it.
soon() { tries=0; until "$@" 2> /dev/null; do [ $tries -lt 200 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
holds() { grep -q "$2" "$1"; }
printf 'a\nb\n' > grows
tail -f -n 1 -s 0.05 grows > seen &
one=$!
soon holds seen b
echo c >> grows
soon holds seen c
kill $one
wait $one 2> /dev/null
cat seen
sleep 0.4 &
tail -f -n 1 -s 0.05 --pid=$! grows
echo "= $?"

echo "-- the last of -n and -c counts"
t head -c 1 -n 1 twelve
t head -n 1 -c 3 twelve
t tail -n 1 -c 3 twelve
t tail -c 3 -n +12 twelve

echo "-- files that come, go and are replaced"
echo one > log
rm -f seen said; tail -f -s 0.05 log > seen & p=$!
soon holds seen one; mv log log.1; : > log; sleep 0.3; echo two >> log; echo three >> log.1; soon holds seen three; kill $p
cat seen
echo one > log
rm -f seen said; tail -F -s 0.05 log > seen 2> said & p=$!
soon holds seen one; mv log log.1; : > log; soon holds said following; echo two >> log; echo three >> log.1; soon holds seen two; kill $p
cat seen
echo one > log
rm -f seen said; tail -f -s 0.05 log > seen 2> said & p=$!
soon holds seen one; : > log; soon holds said truncated; echo two >> log; soon holds seen two; kill $p
cat seen
rm log
rm -f seen said; tail -f --retry -s 0.05 log > seen & p=$!
sleep 0.3; echo one > log; soon holds seen one; mv log log.1; echo two > log; echo three >> log.1; soon holds seen three; kill $p
cat seen
rm -f seen said; (tail --follow=name -s 0.05 log > seen; echo "ended $?" >> seen) &
soon holds seen two; rm log; wait
cat seen
t tail -f no/such
t tail --follow=name no/such
t tail --retry open
(echo x; echo y) | t tail -n 1 -f
(echo x; echo y) | t tail -n 1 -F -

echo "-- wc"
t wc twelve open empty
t wc -l open
t wc -w utf
t wc -c utf
t wc -m utf
t wc -L utf twelve
t wc -lc twelve
t wc bad
t wc -m bad
t wc nofile twelve
t wc --total=only twelve open
t wc --total=always open
t wc --total=never twelve open
t wc . 
wc < twelve
cat twelve | wc
cat twelve | t wc -l -
printf 'twelve\0open\0' | t wc -l --files0-from=-

echo "-- uniq"
printf 'a\na\nb\nB\nb\n\n\nc x\nd x\nc y' > some
t uniq some
t uniq -c some
t uniq -d some
t uniq -D some
t uniq -u some
t uniq -i some
t uniq -ic some
t uniq -f 1 some
t uniq -s 1 some
t uniq -w 1 some
t uniq --group some
t uniq --group=both some
t uniq --all-repeated=prepend some
t uniq some out; cat out
t uniq -c -d some
t uniq -c -D some
t uniq nofile

echo "-- cut"
printf 'a:b:c\nno sign\n:x:\nh\303\251:\303\266\n' > fields
printf 'one:1\nto\n' > table
t cut -d : -f 1 fields
t cut -d : -f 2- fields
t cut -d : -f -2 fields
t cut -d : -f 3,1 fields
t cut -s -d : -f 2 fields
t cut -d : -f 1,3 --output-delimiter=' - ' fields
t cut -d : -f 2 --complement fields
t cut -c 1-3 table
t cut -b 1,3 twelve
t cut -b 2-3,5 --output-delimiter=/ twelve
t cut -f 1 utf
t cut -d : fields
t cut -f 0 fields
t cut -f 3-1 fields
t cut -c 2 -f 1 fields
t cut -z -c 1 zeros | tr '\0' '\n'
t cut -d '' -f 1 fields

echo "-- tr"
r() { printf '%s\n' "\$ tr $*"; printf 'Hello, World 123\n\tx  yy\n' | tr "$@"; echo "= $?"; }
r a-z A-Z
r '[:lower:]' '[:upper:]'
r -d 'l'
r -d '[:digit:][:space:]'
r -s ' l'
r -s 'a-z' 'A-Z'
r -c '[:alnum:]\n' '_'
r -cd '[:alpha:]'
r -cs '[:alpha:]' '\n'
r -ds l ' y'
r abc x
r -t a-z AB
r 'H' '\110\\'
r '\110' 'J'
r 'o' '[x*]'
r 'lo' '[a*1]b'
r '[=o=]' 0
r 'z-a' x
r x
r a b c
r '[:foo:]' x
r 'a' ''
r '\n' ' '
echo

echo "-- cmp"
printf 'one\nTwo\nthree' > other
printf 'one\ntw' > short
t cmp open open
t cmp open other
t cmp -b open other
t cmp -l open other
t cmp -s open other
t cmp open short
t cmp open empty
t cmp -n 4 open other
t cmp -i 5 open other
t cmp -i 1:2 open other
t cmp open other 5 5
t cmp open nofile
t cmp open < other
t cmp open - < open
t cmp -l open short

echo "-- tee"
echo first | t tee one two
cat one two
echo second | t tee -a one > /dev/null
cat one
echo x | t tee no/such three
cat three
printf 'a\0b' | tee zero | tr '\0' x; echo
printf 'a\0b' > other && cmp zero other && echo same

echo "-- what is said where it cannot be written"
for c in "head twelve" "wc twelve" "sort twelve" "cmp twelve open" "cut -c 1 twelve" "tr a b"; do
    $c > /dev/full < twelve; echo "$c: $?"
done
