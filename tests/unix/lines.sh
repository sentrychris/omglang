# lines: comm, join, paste, split, nl, tac, rev, fold, expand, unexpand, tsort, shuf
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
printf 'apple\nbanana\ncherry\nfig\n' > a
printf 'banana\ncherry\ndate\n' > b
echo "-- comm"
t comm a b
t comm -12 a b
t comm -3 --total a b
t comm --output-delimiter=: a b
printf 'b\na\n' > wrong
t comm wrong a
t comm --nocheck-order wrong a
t comm --check-order wrong a
t comm a
t comm a missing
comm - b < a
echo "-- join"
printf '1 ada\n2 bob\n4 dan\n' > names
printf '1 red\n1 blue\n2 green\n3 grey\n' > colours
t join names colours
t join -a 1 -a 2 -e - -o 0,1.2,2.2 names colours
t join -v 1 names colours
t join -v 2 names colours
t join -o auto -e none -a1 names colours
t join -1 2 -2 1 names colours
printf 'A,1,x\nb,2,y\n' > c1; printf 'a,one\nB,two\n' > c2
t join -t , -i c1 c2
t join -t , -i --header c1 c2
t join wrong a
t join -o 3.1 names colours
t join -j 0 names colours
echo "-- paste"
t paste a b
t paste -d , a b
t paste -s a b
t paste -s -d '+\n' a
t paste -d '\0' a b
seq 6 | paste - - -
seq 4 | paste -sd+
t paste a missing
echo "-- split"
seq 25 > n
split -l 10 n; echo "= $?"; wc -l x*; rm x*
split -b 20 n part.; echo "= $?"; wc -c part.*; rm part.*
split -C 10 n; ls x*; cat x* | cmp - n; echo "= $?"; rm x*
split -n 3 n; wc -c x*; rm x*
split -n l/3 n; wc -l x*; rm x*
split -n r/3 n; cat xab; rm x*
t split -n 2/3 n
t split -n l/2/3 n
split -d -a 3 -l 9 --additional-suffix=.txt n num; ls num*; rm num*
split --numeric-suffixes=5 -l 9 n; ls x*; rm x*
split -x -l 1 n; ls x* | tail -n 2; rm x*
split -l 9 --verbose n; rm x*
split -l 9 --filter='wc -l > $FILE.count' n; cat x*; rm x*
seq 700 | split -l 1; ls x* | sed -n '1p;650p;651p;$p'; rm x*
split -5 n; ls x* | wc -l; rm x*
t split -a 1 -l 1 -d n; rm x*
t split -l 0 n
t split missing
echo "-- nl"
printf 'one\n\ntwo\n\n\nthree\n' > gaps
t nl gaps
t nl -ba gaps
t nl -b a -l 2 gaps
t nl -b pt -w 3 -s ') ' gaps
t nl -v 10 -i 5 -n ln gaps
t nl -n rz -w 4 gaps
printf '\\:\\:\\:\nhead\n\\:\\:\nbody\n\\:\nfoot\n\\:\\:\nbody again\n' > pages
t nl -h a -f a pages
t nl -p pages
echo "-- tac and rev"
t tac a
t tac a b
printf 'no end' | tac
printf 'a:b:c' | tac -s :; echo
printf 'a:b:c' | tac -b -s :; echo
t rev a
printf 'héllo wörld\n漢字\n' | rev
echo "-- fold"
t fold -w 4 a
printf 'the quick brown fox jumps\n' | fold -w 10
printf 'the quick brown fox jumps\n' | fold -s -w 10
printf 'a\tb\tc\n' | fold -w 9
# (letters of more than one byte: ours keeps them whole, GNU's cuts them)
t fold -w 0 a
echo "-- expand and unexpand"
printf 'a\tb\tc\n\tx  \ty\n' > tabs
t expand tabs
t expand -t 4 tabs
t expand -t 2,5,9 tabs
t expand -i tabs
t expand -t 4,/8 tabs
expand tabs > blanks
unexpand blanks | od -c
unexpand -a blanks | od -c
unexpand -t 4 blanks | od -c
unexpand -a --first-only blanks | od -c
t expand -t 5,3 tabs
echo "-- tsort"
printf 'shoes hat\nsocks shoes\ntrousers shoes\nhat hat\n' | tsort
printf 'a b c' | tsort; echo "= $?"
printf 'a b b a\n' | tsort > order; echo "= $?"; sort order
echo "-- shuf"
seq 100 > hundred; seq 100 | shuf | sort -n | cmp - hundred; echo "= $?"
[ "$(seq 100 | shuf)" = "$(seq 100)" ]; echo "= $?"
shuf -i 5-9 | sort
shuf -e one two three | sort
seq 100 | shuf -n 7 | sort -u | wc -l
shuf -r -n 50 -e a b | sort -u
shuf -n 0 a; echo "= $?"
shuf -i 1-1000000000 -n 3 | sort -u | wc -l
shuf -o a a; sort a
t shuf -i 9-5
t shuf missing
