# raw: dd, uuencode, uudecode, iconv and file, which care about bytes. The
# answers are those of GNU's coreutils 9.4, sharutils 4.15.2, glibc 2.39 and
# file 5.45.
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
o() { od -An -tx1 "$@"; }
echo "-- dd"
seq 100 > numbers; printf 'aBcD\nxyz\n' > small
t dd if=numbers of=copy status=none; cmp numbers copy && echo same
t dd if=numbers bs=10 count=2 skip=3 status=none
t dd if=numbers bs=5 count=7 iflag=count_bytes status=none; echo
t dd if=numbers bs=10 skip=95 iflag=skip_bytes count=1 status=none; echo
t dd if=small conv=ucase status=none; t dd if=small conv=lcase status=none; t dd if=small conv=swab status=none | o
t dd if=small cbs=6 conv=block status=none | o; dd if=small cbs=6 conv=block status=none | dd cbs=6 conv=unblock status=none
printf 'abc' | dd bs=8 conv=sync status=none | o; printf 'Az09\n' | dd conv=ebcdic status=none | o; printf 'Az09\n' | dd conv=ebcdic status=none | dd conv=ascii status=none
printf '0123456789' > ten; t dd if=small of=ten bs=1 seek=4 count=2 conv=notrunc status=none; cat ten; echo
t dd if=small of=ten bs=1 seek=2 count=1 status=none; cat ten; echo
t dd if=small of=hole bs=1k seek=3 status=none; wc -c < hole; o hole | tail -n 2
t dd if=small of=ten conv=excl status=none; t dd if=small of=none-yet conv=nocreat status=none; test -e none-yet; echo "= $?"
t dd if=nothing status=none; t dd bs=x if=small; t dd wrong=1
(cat small; sleep 0.1; cat small) | dd bs=64k count=1 iflag=fullblock status=none | wc -c
dd if=numbers of=/dev/null bs=100 2>&1 | head -n 2; dd if=numbers of=/dev/null bs=100 count=1 2>&1 | head -n 2
echo "-- uuencode, uudecode"
printf 'hello\n\001\002\377' > bytes; chmod 640 bytes
uuencode bytes name; uuencode -m bytes name; uuencode name < bytes | sed 1d
uuencode numbers n | sed -n 2,3p; uuencode bytes got | uudecode; cmp bytes got && stat -c %a got
uuencode -m bytes got | uudecode -o other; cmp bytes other && echo same; uuencode bytes x | uudecode -o /dev/stdout | o
(echo before; uuencode bytes got; echo after) | uudecode -o - | o; echo none | uudecode; echo "= $?"
: > empty; uuencode empty e
echo "-- iconv"
printf 'Gr\303\274n \342\202\254 \320\234\320\270\321\200\n' > utf8
t iconv -f UTF-8 -t UTF-16LE utf8 | o; t iconv -t UTF-16 utf8 | o; t iconv -t UTF-32BE utf8 | o
t iconv -t KOI8-R utf8 | o; t iconv -c -t KOI8-R utf8 | o; t iconv -c -t CP1252 utf8 | o
printf '\317\360\350\342\345\362\n' | iconv -f CP1251; printf '\223\372\226\173\214\352\n' | iconv -f SHIFT_JIS; printf '\306\374\313\334\270\354\n' | iconv -f EUC-JP
printf '\326\320\316\304\n' | iconv -f GBK; printf '\244\244\244\345\n' | iconv -f BIG5; printf '\307\321\261\333\n' | iconv -f EUC-KR; printf '\0201\0201\n' | iconv -f CP437
printf '\346\227\245\346\234\254\n' | iconv -t ISO-2022-JP | o; printf '\360\237\230\200\n' | iconv -t GB18030 | o
printf 'ab\377cd\n' | iconv -t LATIN1; echo "= $?"; printf 'ab\377cd\n' | iconv -c -t LATIN1; printf 'ab\303' | iconv -t LATIN1; echo "= $?"
printf '\342\200\234caf\303\251\342\200\235 \342\200\246\n' | iconv -t ASCII//TRANSLIT; t iconv -f nothing utf8; t iconv nothing; t iconv -t LATIN1 -o out bytes; ls out
t iconv --from-code=UTF-8 --to-code UTF-16LE utf8 | o; t iconv --to-code=UTF-16BE --output=out utf8; o < out
echo "-- file"
mkdir folder; ln -s bytes link; ln -s nowhere broken; printf '#!/bin/sh\necho\n' > script; printf '#!/usr/bin/env python3\n' > snake
printf '{"a": [1, 2]}\n' > json; printf '<!DOCTYPE html>\n<p>x\n' > page; printf 'a\r\nb\r\n' > dos; printf 'caf\351\n' > latin
printf '\211PNG\r\n\032\n\0\0\0\rIHDR\0\0\0\020\0\0\0\010\010\006\0\0\0' > png; printf 'GIF89a\020\0\010\0' > gif; gzip -nc small | head -c 20 > gz
printf '#include <stdio.h>\nint main(void) { return 0; }\n' > main; printf '%%PDF-1.7\n' > pdf; printf 'a,b\n1,2\n3,4\n' > csv
all="empty small utf8 bytes folder link broken script snake json page dos latin png gif main pdf csv"
t file $all; t file -b -i $all; t file --mime-type -L link small; t file -b nothing; echo "= $?"
printf 'small\nutf8\n' | t file -f -; cat small | t file -
