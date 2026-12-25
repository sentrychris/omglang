# grep: options, exit codes, expressions. The -- lines say what a part is about.
t() { echo "\$ grep $*"; grep "$@"; echo "= $?"; }
printf 'alpha beta\nBeta gamma\n\ngamma-ray 12\nalphabet\nx99 y7\nend' > a
printf 'one\ntwo beta\nthree\n' > b
printf 'caf\303\251 \342\200\234word\342\200\235\nna\303\257ve\n' > u
printf 'text\n\0binary beta\n' > bin
echo "-- plain"
t beta a
t -i beta a
t -v a a
t -n beta a b
t -c beta a b bin
t -h beta a b
t -H beta a
t -l beta a b nosuch
t -L beta a b
t -q beta a
t -q nothing a
t -s beta nosuch
t -a -c beta bin
t end a
t '' a
t -c '' a
t nothing /dev/null
echo "-- around"
printf '%s\n' 1 2 3 x 5 6 7 8 9 x 11 x 13 14 15 16 17 > n
t -A 1 x n
t -B 1 x n
t -C 2 x n
t -n -A1 -B2 x n
t -m 2 x n
t -m 1 -A 2 x n
t -c -m 2 x n
t -v -c x n
echo "-- parts"
t -o 'a[a-z]*' a
t -on '[a-z][0-9]*' a
t -b beta a
t -ob a a
t -w alpha a
t -w beta a
t -x three b
t -x -v three b
t -w word u
t -o 'n.*v' u
t -o 'caf.' u
t -c . u
echo "-- expressions"
t 'al*p' a
t '^[A-Z]' a
t '[0-9]\{2\}$' a
t -E '[0-9]{2}$' a
t -E '(alpha|x)[a-z9]+' a
t 'alpha\|x9' a
t 'a\+m' a
t -E 'a+m' a
t -E 'gam?ma' a
t '\(a\).*\1' a
t -E '(.)(.).*\2\1' a
t '\bbe' a
t '\<b' a
t 'a\>' a
t '\w\W\w' a
t -E '^$' a
t '[[:upper:]]' a
t '[^[:alnum:] ]' a
t '[]x]' a
t '*' n
t -F 'a.' a
t -F -e 1 -e x n
t -e beta -e one a b
t -E 'a{1' a
t '\(' a
t -E '(' a
t '[' a
printf 'beta\none\n' > f
t -f f a b
t -F -x -f f a b
t -i 'CAFÉ' u
t -i 'NAÏVE' u
echo "-- from a pipe"
printf 'a\nb\n' | grep b; echo "= $?"
printf 'a\nb\n' | grep -c . -; echo "= $?"
printf 'a\nb\n' | grep -H b; echo "= $?"
echo "-- directories"
mkdir -p d/e d/skip
echo beta > d/1.txt; echo beta > d/e/2.log; echo beta > d/skip/3.txt
grep -r beta d | cat > found
grep -c . found
grep -x 'd/1.txt:beta' found
grep -x 'd/e/2.log:beta' found
t -r --include='*.log' beta d
t -rl --exclude='*.txt' beta d
t -rh --include='1.*' beta d
t -rl --exclude-dir=skip --include='*.txt' beta d
t beta d
(cd d/e && grep -r beta)
echo "-- wrong"
t
t -Y x a
t -m x beta a
