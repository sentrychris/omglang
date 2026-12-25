# stty on a terminal of its own, which `script` makes. Each step begins with
# what a new terminal has.
cat > inside.sh <<'END'
new=$(stty -g)
t() { q "$@"; stty -g; stty; stty "$new"; }
q() { echo "\$ stty $*"; stty "$@"; echo "= $?"; }
echo "$new"
q -a
q
q size
q speed
for one in parenb parodd cmspar cs5 cs6 cs7 cs8 hupcl hup cstopb cread clocal crtscts \
           ignbrk brkint ignpar parmrk inpck istrip inlcr igncr icrnl ixon ixoff tandem iuclc ixany imaxbel iutf8 \
           opost olcuc ocrnl onlcr onocr onlret ofill ofdel tabs \
           isig icanon iexten echo echoe crterase echok echonl noflsh xcase tostop echoprt prterase echoctl ctlecho echoke crtkill flusho \
           evenp parity oddp nl cbreak pass8 litout raw cooked decctlq lcase LCASE; do
    t $one
    t -$one
done
for one in nl0 nl1 cr0 cr1 cr2 cr3 tab0 tab1 tab2 tab3 bs0 bs1 vt0 vt1 ff0 ff1 sane ek crt dec; do t $one; done
stty raw -echo; t sane
for key in intr quit erase kill eof eol eol2 swtch start stop susp rprnt werase lnext discard; do t $key ^X; done
for key in a ^A ^a ^? ^- undef '' 0x1f 017 200 ^[ ^@ ^_ ' ' é 255 0; do t eol "$key"; done
for key in 256 0x 0x1g 08 -1 xx; do q eol "$key"; done
t min 5 time 10 -icanon
t min 0x10 time 010 raw
t -echo -icanon min 0 intr ^G ixoff
for speed in 50 75 110 134 134.5 150 200 300 600 1200 1800 2400 4800 9600 19200 38400 57600 115200 230400 460800 500000 576000 921600 1000000 4000000 exta extb; do
    stty $speed; echo "$speed: $? $(stty speed)"; stty "$new"
done
t drain -echo
t ispeed 9600
t ospeed 1200
for wrong in foo -foo -cs8 -nl0 -min -intr -sane -crt -dec -ek 12345 intr min rows cols "min x" "min 256" "rows x" "ispeed 3" "echo foo" "-echo -a" "-g echo" "-a -g" "-a foo" \
             1:2:3 "$new:0" "x$new"; do
    q $wrong
    [ "$(stty -g)" = "$new" ] || echo "it has changed"
done
q --all
q -F /dev/tty size
q -F/dev/tty speed
q --file=/dev/tty -a
q --file /dev/tty -echo
stty; stty "$new"
q -F nosuch
q -F inside.sh
q -F
q < /dev/null
q -a < inside.sh
stty size speed
END
/usr/bin/script -qec "/usr/bin/stty rows 30 cols 70; /bin/bash inside.sh > said" /dev/null < /dev/null > /dev/null
cat said
