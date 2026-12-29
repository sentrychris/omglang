# names: pathchk, tput, getconf and who. The answers are those of GNU's
# coreutils 9.4, ncurses 6.4 and glibc 2.39.
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
echo "-- pathchk"
long=$(printf '%0300d' 0)
t pathchk a/b/c; t pathchk ""; t pathchk "$long" | tail -n 1; t pathchk -p "a b"; t pathchk -p "fifteen_letters"; t pathchk -p good.name_1
t pathchk -P -- -x; t pathchk -P ""; t pathchk --portability "ok" "not ok"; t pathchk --portability ok; : > plain; t pathchk plain/x; t pathchk; t pathchk -p "a/-b"
echo "-- tput"
for what in bold sgr0 "setaf 1" "setab 4" "setaf 12" "cup 4 9" clear el smul rmul rev civis cnorm smcup rmcup cuu1 "cuf 3" home; do printf '%s: ' "$what"; tput -T xterm-256color $what | od -An -c; done
t tput -T xterm-256color colors; t tput -T dumb colors; t tput -T dumb bold; t tput -T xterm nothing; t tput -T no-such-terminal bold; t tput -T xterm am
printf 'bold\nsgr0\n' | tput -T xterm -S | od -An -c
echo "-- getconf"
for what in PAGESIZE PAGE_SIZE CLK_TCK _POSIX_VERSION PATH CHAR_BIT INT_MAX INT_MIN LONG_BIT UINT_MAX LINE_MAX; do t getconf $what; done
[ "$(getconf _NPROCESSORS_ONLN)" = "$(nproc)" ]; echo "= $?"; t getconf NAME_MAX .; t getconf no_such_name; t getconf
echo "-- who"
: > nobody; t who nobody; t who -q nobody; t who -H nobody; t who -b nobody
