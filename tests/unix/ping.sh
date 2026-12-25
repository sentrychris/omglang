# ping asks this machine itself. How long it takes is different each time.
same() {
    sed 's/time=[0-9.]* ms/time=N ms/; s/, time [0-9]*ms/, time Nms/; s/= [0-9.]*\/[0-9.\/]* ms/= T ms/; s/, pipe [0-9]*//; s/^\[[0-9]*\.[0-9][0-9][0-9][0-9][0-9][0-9]\] /[NOW] /'
}
t() { echo "\$ ping $*"; ping "$@" > said; echo "= $?" >> said; same < said; }
t -c 2 -i 0.01 127.0.0.1
t -c 3 -i 0.01 -q 127.0.0.1
t -c 1 -s 20 127.0.0.1
t -c 1 -s 1472 -M do 127.0.0.1
t -c 1 -s 30000 127.0.0.1
t -c 1 -p ff01 127.0.0.1
t -c 1 -p f 127.0.0.1
t -c 1 -t 7 127.0.0.1
t -c 1 -D 127.0.0.1
t -c 2 -i 0.01 -O 127.0.0.1
t -c 2 -i 0.01 localhost
t -c 1 -n localhost
t -4 -c 1 localhost
t -c 1 -I 127.0.0.1 127.0.0.2
t -c 2 -w 20 -i 0.01 127.0.0.1
echo "-- until somebody stops it"
timeout -s INT 1 ping -i 0.1 127.0.0.1 | same | sed -n '1,3p; s/^[0-9]* packets transmitted, [0-9]* received/N packets transmitted, N received/p; /^rtt/p'
echo "-- mistakes"
ping -c 1 no.such.machine.invalid; echo "= $?"
ping -c 1 -I 192.0.2.1 127.0.0.1; echo "= $?"
