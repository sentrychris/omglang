# what is true, and what comes out: expr, test, printf
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
test=$(which test); printf=$(which printf)
echo "-- expr"
t expr 1 + 2 '*' 3
t expr '(' 1 + 2 ')' '*' 3
t expr 7 / 2
t expr -7 / 2
t expr -7 % 3
t expr 99999999999999999999 + 1
t expr 99999999999999999999 '*' 99999999999999999999
t expr 5 - 5
t expr 1 / 0
t expr 10 '<' 9
t expr abc '<' abd
t expr 10 '>=' 9
t expr a = a
t expr '' '|' b
t expr 0 '|' ''
t expr a '&' b
t expr a '&' 0
t expr 1 '|' 1 / 0
t expr hello : 'h.*l'
t expr hello : 'h\(.*\)o'
t expr hello : ello
t expr hello : 'x\(.\)'
t expr abab : '\(ab\)\1'
t expr match hello 'h[a-e]*'
t expr length 'héllo'
t expr length ''
t expr substr hello 2 3
t expr substr hello 0 3
t expr substr hello 4 99
t expr index hello lo
t expr index hello x
t expr + length
t expr a + 1
t expr 1 +
t expr 1 2
t expr
t expr ')'
echo "-- test"
mkdir d; echo x > f; : > empty; ln -s f link; ln -s nowhere broken; chmod 600 f; chmod 1755 d; cp f run; chmod 755 run
touch -d 2001-01-01 old; touch -d 2002-02-02 new
q() { "$test" "$@"; echo "$* : $?"; }
q -e f; q -e missing; q -f f; q -f d; q -d d; q -s f; q -s empty; q -L link; q -h f; q -L broken; q -e broken
q -r f; q -w f; q -x f; q -x run; q -x d; q -k d; q -u f; q -g f; q -O f; q -G f; q -c /dev/null; q -b /dev/null; q -p f; q -S f
q new -nt old; q old -nt new; q old -ot new; q f -ef link; q f -ef empty; q f -nt missing; q missing -ot f
q a = a; q a = b; q a != b; q -n ''; q -z ''; q -n x; q x; q ''; q
q 1 -eq 01; q 2 -gt 1; q -1 -lt 0; q ' 5 ' -le 5; q a -eq 1; q 5 -ne 5; q 3 -ge 4
q ! a; q ! ''; q ! a = b; q a -a b; q a -a ''; q '' -o b; q '(' a = a ')'; q ! '(' a = a ')'; q '(' '' -o b ')' -a c
q '!'; q '('; q -f; q a = ; q '(' a
echo x | "$test" -p /dev/stdin; echo "= $?"
"$test" -t 0 < /dev/null; echo "= $?"
echo "-- printf"
p() { "$printf" "$@"; echo "= $?"; }
p 'plain\n'
p '%s-%s\n' a b c
p '%d %i %5d|%-5d|%05d\n' 1 2 3 4 5
p '%x %X %#x %o %#o\n' 255 255 255 8 8
p '%c%c\n' abc d
p '%.2f %e %g %10.3f|\n' 3.14159 12345.678 0.0001 2.5
p '%s\n' 'a\tb'
p '%b\n' 'a\tb'
p '%b' 'stop\chere'
p '%%\n'
p '\101\x42\u20ac\U0001F600\e\n'
p '%b' '\0101\102\x42\u20ac\n'
p '%d\n' 0x1f 010 "'a"
p '%d\n' abc
p '%d\n' 12abc
p '%s %d\n'
p '%*d|%-*d|%.*s\n' 5 1 5 2 2 abc
p '%u\n' 3
p
find . -name f -exec printf 'found %s\n' {} ';'
printf '%s\n' f d | xargs -n 1 test -d; echo "= $?"
