# du and df. How many blocks a file takes is up to the disk, so most of this
# counts files or bytes.
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
d() { printf '%s\n' "\$ du $*"; du "$@" > ../said; local code=$?; sort ../said; echo "= $code"; }
mkdir -p tree/a/b tree/c tree/.h
cd tree
printf '%1000s' '' > a/one
printf '%2000s' '' > a/b/two
printf '%70000s' '' > c/three
printf '' > c/none
printf 'x' > .h/x
ln -s ../a c/way
ln -s nowhere c/broken
touch -d '2001-02-03 04:05' a/one a/b/two a/b a
d --inodes
d --inodes -a
d --inodes -s
d --inodes -d 1
d --inodes -S
d --inodes -c a c
d --inodes a a a/b
d --inodes -l a a/b
d -b
d -ab
d -sb a c .h
d -bS
d -b -d 1 a
d -b a/one c/three nofile
d -b --max-depth=0
d -abL a c/way
d -bD c/way
d -b c/way
d -ab -t 2000
d -ab -t -100
d -ab --exclude='*o*'
d -ab --exclude=c --exclude='a/b'
d -ab --apparent-size -h
d -ab --si
d -ab -B 512
d -ab -BK
d -ab -BKB
d -ab -B kB
d -ab -m
d -b --time a
d -ab --time --time-style=+%Y a
d -b --time --time-style=full-iso a/one
d -b --time --time-style=x a
d -b0 a | tr '\0' ';' | head -n 0
d -s -a
d -s -d 1
d -B x
d -t x
d -d x
d -b ''
d -L c
printf 'a\0c\0' | t du -sb --files0-from=-
printf '*e\n' > ../not; d -ab -X ../not
[ "$(du -sk c/three | cut -f 1)" -ge 68 ] && echo "blocks are counted"
[ "$(du -s . | cut -f 1)" -le "$(du -sB1 . | cut -f 1)" ] && echo "in units"
cd ..

echo "-- df"
h() { printf '%s\n' "\$ df $*"; df "$@" / > said; local code=$?; head -n 1 said | tr -s ' '; echo "= $code"; }
h
h -h
h -H
h -T
h -i
h -P
h -Ph
h -BM
h -B 1000
h -B 3K
h -B 512
h -PB 512
h --output
h --output=target,size,file
h --output=nosuch
h -i --output
h --output=size,size
h -B x
h -t nosuch
h -t a -x a
df --output=target / /proc /proc/self | tail -n +2
df --output=file /etc / | tail -n +2
df -T /proc | tail -n 1 | tr -s ' '
df --total --output=source,target / | tail -n 1 | tr -s ' '
df --total --output=target / | tail -n 1
t df nofile
[ "$(df --output=size -B1 / | tail -n 1)" -ge "$(df --output=used -B1 / | tail -n 1)" ] && echo "more than is used"
df -h / | tail -n 1 | grep -cE '[0-9]%'
