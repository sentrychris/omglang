# diff
d() { printf '%s\n' "\$ diff $*"; diff "$@"; echo "= $?"; }
printf 'one\ntwo\nthree\nfour\nfive\nsix\nseven\neight\nnine\nten\neleven\ntwelve\n' > old
printf 'one\nTWO\nthree\nfour\nfive\nsix\nnew\nseven\neight\nnine\ntwelve\nend' > new
printf 'one\ntwo \n\nthree\nfour\n  five\nsix\nse ven\nEight\nnine\nten\neleven\ntwelve\n' > blank
printf '' > nothing
printf 'a\0b' > bin1
printf 'a\0c' > bin2
printf 'int a() {\n    1\n    2\n    3\n    4\n}\n\nint b() {\n    1\n    2\n    3\n    4\n}\n' > f.c
printf 'int a() {\n    1\n    2\n    3\n    4\n}\n\nint b() {\n    1\n    2\n    3\n    5\n}\n' > g.c
printf 'a\r\nb\r\n' > dos
printf 'a\nb\n' > unix
touch -d '2001-02-03 04:05:06.789' old; touch -d '2002-03-04 05:06:07' new
touch -d '2001-02-03 04:05:06' f.c g.c
d old old
d old new
d new old
d -u old new
d -U 0 old new
d -U1 old new
d -c old new
d -C 1 old new
d -e old new
d -n old new
d -y old new
d -y -W 40 old new
d -y -W 40 --left-column old new
d -y -W 40 --suppress-common-lines old new
d -q old new
d -s old old
d -q bin1 bin2
d bin1 bin2
d -a bin1 bin2 | tr '\0' 0
d -u --label left --label right old new
d old blank
d -b old blank
d -w old blank
d -B old blank
d -i old blank
d -bBi old blank
d -wBi old blank
d -E old blank
d -Z old blank
d -I '^t' old new
d -u -p f.c g.c
d -u -F '^int' f.c g.c
d dos unix
d --strip-trailing-cr dos unix
d nothing old
d old nothing
d -u --label x --label y nothing unix
d old nofile
d -N old nofile | head -n 2
d old - < new
d - - < new
d -T old new
d -t dos dos
d --normal old new
d --nosuch old new
d old
d old new old
d -u -c old new
mkdir -p p/sub p/only q/sub q/other
echo a > p/x; echo b > q/x; echo same > p/same; echo same > q/same
echo 1 > p/sub/s; echo 2 > q/sub/s; echo here > p/left; echo there > q/right
echo k > p/only/k; mkdir p/kind; echo file > q/kind; echo o > p/x.o
d p q
d -r p q
d -rq p q
d -rs p q
d -rN p q
d -rN -x '*.o' -x only p q
d -r -x sub p q
d --brief p q
d p/x q
d p q/x
d -ru --label a --label b p/sub q/sub
d -rP p q 2> /dev/null | head -n 0
# folders that contain themselves
mkdir -p l1 l2 l3
ln -s . l1/self; ln -s . l2/self
ln -s ../l1 l1/up; ln -s ../l2 l2/up
echo 1 > l1/f; echo 2 > l2/f; echo 1 > l3/f
d -r l1 l2
d -r l1 l3
d -r --no-dereference l1 l2
d -r -X no/such l3 l3
diff old new > /dev/full; echo "= $?"
