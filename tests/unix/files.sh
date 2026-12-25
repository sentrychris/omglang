# ls, cat, cp, mv, rm, mkdir: what is on the disk afterwards. Everything here
# is made here, and has a name inside this directory.
t() { echo "\$ $*"; "$@"; echo "= $?"; }
echo "-- mkdir"
t mkdir a
t mkdir a
t mkdir x/y/z
t mkdir -p x/y/z a
t mkdir -m 700 secret
t ls -a
t ls -R x
ls -ld secret | while read -r mode _; do echo "$mode"; done
echo "-- cat"
printf 'one\n\n\n\ttwo\nend' > a/f
printf 'more\n' > a/g
t cat a/f a/g
t cat -n a/f a/g
t cat -b a/f
t cat -s a/f
t cat -A a/f
t cat -E a/g nosuch a/g
printf '\001\177\200\377\n' > a/odd
t cat -v a/odd
t cat a
echo in | cat - a/g
echo in | cat
echo "-- cp"
t cp a/f copy
t cat copy
t cp a/f a/g x
t ls x
t cp a b
t cp -r a b
t ls b
t cp -r a b
t ls b b/a
t cp a/f a/f
t cp a/f ./a/f
t cat a/f
t cp a/f a/g nosuch
t cp nosuch b
t cp a/f nosuch/f
t cp -n a/g copy
t cat copy
t cp -v a/g copy
t cat copy
cp "$(which true)" run
t cp run run2
./run2; echo "= $?"
t cp -t x run a/odd
t ls x
t cp a/f a/g copy
echo "-- mv"
t mv copy moved
t mv moved a
t ls a
t mv a/moved a/f x
t ls a x
t mv x x/y
t mv nosuch a
t mv b/a a/g
t mv a/g b/a
t ls b/a
t mv b renamed
t mv run run2
t ls
echo "-- rm"
t rm nosuch
t rm -f nosuch
t rm -f
t rm renamed
t rm run2 renamed
t rm -r renamed secret
t rm -d x
t mkdir empty
t rm -d empty
t rm -r a
t rm
t ls
mkdir -- -dash
t ls -- -dash
t rm -r -- -dash
echo "-- ls"
t rm -r x
mkdir -p d/sub
cp "$(which true)" d/runs
printf '%s' 12345 > d/five
printf '%s' 1234567890 > d/ten
printf '' > d/.hidden
printf '' > 'd/with blank'
t ls d
t ls -a d
t ls -A d
t ls -F d
t ls -p d
t ls -r d
t ls -1 d d/five
t ls -d d
t ls -R d
t ls nosuch d/five
t ls -S d/ten d/five
t ls -rS d/ten d/five
ls -l d/ten d/five | while read -r mode n _ _ size _ _ _ name; do echo "$mode $size $name"; done
ls -l d/runs | while read -r mode _; do echo "$mode"; done
