# bytes: od, strings, base64, base32, md5sum and its sisters, cksum
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
printf 'hello\0world\n\377\200\001~\t\\ end' > f
printf 'one\n' > one
: > empty
echo "-- od"
t od f
t od -c f
t od -a f
t od -b f
t od -x f
t od -A x -t x1z f
t od -A d -t d1 -t u2 f
t od -A n -t x1 -t c one
t od -t o8 -t x8 -t d8 -t u8 f
t od -t x1 -j 3 -N 5 f
t od -j 0x10 f
t od -w5 -t x1 f
t od -t x2 --endian=big f
t od -t d4u4 f
t od -c empty
t od -c one f
t od -j 100 f
t od -t q f
head -c 100 /dev/zero | od
head -c 100 /dev/zero | od -v -t x4
printf '\000\000\200\077\000\000\300\377\333\017\111\100\001\000\000\000' | od -t f4
printf '\000\000\000\000\000\000\360\077\030\055\104\124\373\041\011\100' | od -t f8
printf '\000\000\200\177\000\000\300\177\000\000\000\200\377\377\177\177' | od -f
printf 'ab\0long enough\0\001x\0' | od -S 4
echo "-- strings"
printf 'ab\0long enough\0\001x\0\377four\nlast one' > s
t strings s
t strings -n 2 s
t strings -8 s
t strings -t x s
t strings -t d s
t strings -f s one
strings < s
t strings missing
echo "-- base64"
t base64 f
base64 -w 10 f
base64 -w 0 f; echo
base64 f | base64 -d | cmp - f; echo "= $?"
seq 200 > numbers; base64 numbers | base64 -d | cmp - numbers; echo "= $?"
base64 < empty
printf 'aGVs\nbG8=' | base64 -d; echo
printf 'aGVs!bG8=' | base64 -d; echo "= $?"
printf 'aGVs!bG8=' | base64 -di; echo "= $?"
printf 'aGVsbG' | base64 -d; echo "= $?"
t base32 f
base32 f | base32 -d | cmp - f; echo "= $?"
printf 'NBSWY3DP1' | base32 -d; echo "= $?"
echo "-- checksums"
for c in md5sum sha1sum sha224sum sha256sum sha384sum sha512sum cksum; do
    t $c f empty
    $c < one
    seq 20000 | $c
done
t sha256sum -b one
t sha256sum --tag one
t sha256sum -z one | tr '\0' '\n'
t sha256sum missing one
sha256sum f one empty > list
t sha256sum -c list
t sha256sum -c --quiet list
t sha256sum -c --status list
echo changed > one
t sha256sum -c list
t sha256sum -c --status list
rm empty
t sha256sum -c list
t sha256sum -c --ignore-missing list
echo nonsense >> list
t sha256sum -c --ignore-missing list
t sha256sum -c --strict --ignore-missing list
t sha256sum -c one
sha512sum --tag f | sha512sum -c
echo x > 'back\slash'; sha1sum 'back\slash' | tee list; sha1sum -c list
t cksum -a sha256 f
t cksum -a sha256 --untagged f
t cksum -a bsd f
t cksum -a sysv f one
cksum -a md5 f | cksum -c
t cksum -a nothing f
