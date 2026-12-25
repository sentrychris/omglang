# xargs
x() { printf '%s\n' "\$ xargs $*"; xargs "$@"; echo "= $?"; }
lines() { printf 'a b\n"c d"  e\nf\\ g '"'"'h  i'"'"'\n\n  j\n'; }
lines | x
lines | x echo
lines | x -n 1
lines | x -n 2 echo x
lines | x -L 1
lines | x -L 2 echo -
lines | x -I '{}' echo '<{}>' '{}{}'
lines | x -i echo '[{}]'
lines | x -d '\n' -n 1 echo
lines | x -d ' ' echo
lines | x -s 12 echo
lines | x -s 12 -x echo
lines | x -s 3 echo
lines | x -E e echo
lines | x -t echo
printf 'a\0b c\0\0d' | x -0 -n 1 echo +
printf 'a\0b c\0' | x -0 -I X echo '(X)'
printf '' | x echo none
printf '' | x -r echo none
printf ' \n \n' | x echo none
printf 'a b\n' | x -I '{}' -n 1 echo '{}'
printf 'a\nb \n c\nd' | x -L 1 echo
printf 'a \nb\n' | x -L 1 echo
printf '"open\n' | x echo
printf "it's\n" | x echo
printf '1 2 3' | x -n 1 /bin/sh -c 'exit $0'
printf '1 0 3' | x -n 1 /bin/sh -c 'echo $0; exit $(($0 * 85))'
printf '1 0 3' | x -n 1 /bin/sh -c 'kill -9 $$'
printf 'a' | x nosuchprogram
printf 'a' | x /etc/passwd
printf 'a b' | x -n 0 echo
printf 'a b' | x -q echo
printf 'a b' | x --max-args=1 --no-run-if-empty echo
printf 'x y' > names; x -a names echo < /dev/null
printf 'a b c d e f' | x -n 2 -P 3 echo | sort
printf 'a b' | x cat
printf 'h\303\251 w' | x -n 1 echo
printf '1\n2\n3\n' > n
x -a n -n 1 /bin/sh -c 'echo $0; exit 200'
x -a n -n 1 /bin/sh -c 'echo $0; kill -9 $$'
x -a n -n 1 /bin/sh -c 'echo $0; exit 255'
x -a n -n 1 /bin/sh -c 'echo $0; exit 3'
