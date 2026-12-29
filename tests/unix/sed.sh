# sed: one script after the other, each with fresh files. What it writes to
# files is shown after what it says.
f3=$(printf 'a\nb\nc.')
s() {
    printf '%s\n' "\$ $*"
    mkdir -p at/sub/bk
    cd at || exit
    printf "$text" > f1
    printf 'a\nb\nc' > f3
    printf "$text" > sub/f
    printf 's/e/E/\na\\\nxx\n' > scr
    printf '#n\np\n' > scr2
    printf "$text" | sed "$@"
    echo "= $?"
    local f
    for f in *.k *.b out* sub/*.b sub/bk/* f1 f3 sub/f; do
        [ -f "$f" ] || continue
        case $f in
            f1 | sub/f) [ "$(printf "$text"; echo .)" = "$(cat "$f"; echo .)" ] && continue ;;
            f3) [ "$(cat f3; echo .)" = "$f3" ] && continue ;;
        esac
        echo "-- $f"
        cat "$f"
    done
    cd ..
    rm -r at
}
text='one two\nthree four\n\nfive six seven\nx/y\\z\n'
s 'p;p'
s 'p;;p'
s '{p;p}'
s '{p};p'
s '{p}p'
s '{{p}}'
s '{p'
s 'p}'
s '}'
s '2{p;}'
s '2{;p}'
s '{;;}'
s ''
s ';'
s '#n
p'
s '#no
p'
s -e '#n' -e p
s '#n'
s '# c
p'
s 'p # c'
s 'p # c
p'
s 'y/a/b/;p'
s y/a/b/p
s y/ab/c/
s 'y/abc/\n\t\\/'
s 'y,a\,b,xyz,'
s 'y/a\bc/xyzw/'
s s/a
s s/a/b
s s/a/b/gg
s s/a/b/pp
s s/a/b/0
s 's/a/b/2 3'
s s/a/b/x
s 's/a/b/ ; p'
s 's/a/b/ p'
s 's/a/b/}'
s '{s/e/b/}'
s 's/\(e\)/\2/'
s 's/e/\1/'
s 's/*/x/'
s 's/\(*\)/x/'
s -E 's/a**/x/'
s 's/e\{2\}/X/'
s 's/e\{2/X/'
s -E 's/e{,2}/X/'
s 's/[/X/'
s 's/[]/X/'
s 's/[a/]/X/'
s 's/\(e/X/'
s -E 's/(e/X/'
s 's/e\)/X/'
s 1,2
s 1,p
s ,2p
s 1,2,3p
s '1 , 2 p'
s '1 2p'
s '1!!p'
s '1! !p'
s '1!  p'
s 0p
s 0,2p
s 0,/e/p
s '0,/e/!p'
s '0~2p'
s '1~2p'
s '2~0p'
s '0~4p'
s '2,~2p'
s 2,+1p
s +1p
s '~1p'
s '$p'
s '$!p'
s '$,1p'
s 2,1p
s /e/,/e/p
s /two/,/three/p
s /E/Ip
s /e/MIp
s /e/xp
s '\xex p'
s '\xe\xtp'
s '\,/y,p'
s '/x\/y/p'
s s,x/y,A,
s 's|e\|o|A|g'
s 's.e\.o.A.g'
s '/\n/p'
s '$!N;/\n/p'
s '$!N;s/\n/ /'
s 'N;N;s/\n/+/2'
s 's/$/\n/'
s 's/$/\
/'
s 's/$/a
b/'
s 's/e/[&]/3'
s 's/e/[&]/2g'
s a
s 'a\'
s 'a\
'
s 'a\
foo'
s 'a foo\'
s 'a foo\
bar'
s '1a foo
2a bar'
s 'a\foo'
s 'a\	foo'
s 'a\\foo'
s 'a  \  foo'
s 'i\
  foo'
s '$a\
'
s -e 'a\' -e foo
s -e 'a foo' -e p
s -e 'i\' -e '  a' -e p
s '1d;a x'
s '2,3c foo'
s '2,3!c foo'
s '$!{2,3c foo
}'
s '2c\
foo\
bar'
s '/five/c x'
s 2q
s '2q 5'
s '2q5;p'
s 1,2q
s 2Q
s 'q;p'
s 'a x
q'
s 'a x
Q'
s 'i x
q'
s =
s 2=
s 1,2=
s l
s 'l 1'
s 'l 5'
s l0
s -l 5 -n l
s -l 1 -n l
s -n 'l;l 3'
s 'b;p'
s 'b x;p;:x'
s 'b x; p; : x'
s :x
s :
s ': '
s 1:x
s ':x;:x'
s 't;s/e/X/;t;s/$/!/'
s 'T;s/$/!/'
s 's/e/X/;T;s/$/!/'
s 's/e/X/;ta;s/$/?/;:a'
s 's/e/X/;ta
s/$/?/;:a'
s -n '$='
s 'n;d'
s '$!n;d'
s 'N;P;D'
s '$!N;P;D'
s 'h;G'
s 'H;x'
s '1!G;h;$!d'
s 'x;p;x'
s G
s '/^$/d'
s '/./,$!d'
s 'r nofile'
s r
s w
s 'r /dev/stdin'
s 'w out'
s 'w out
p'
s 's/e/X/w out'
s s/e/X/w
s 'R f1'
s '2R f1'
s 'W out'
s 'z;s/^$/x/'
s F
s v
s 'v 4.2'
s k
s pq
s dp
s u
s 's/\w\+/[&]/g'
s 's/\b/|/g'
s 's/\B/|/g'
s 's/\</</g'
s 's/\>/>/g'
s 's/\`./X/'
s 's/.\'"'"'/X/'
s 's/x*/-/g'
s 's/o*/-/2'
s 's/e*$/-/'
s s/^/-/g
s 's/.*/\U&/'
s 's/\w*/\u&/2'
s 's/.*/\L\u&/'
s 's/.*/\u\L&/'
s 's/\(.\)\(.*\)/\U\1\E\2/'
s 's/\(.\)\(.*\)/\l\1\U\2/'
s 's/e/\x26/'
s 's/e/\o101\d066\x43/'
s 's/\x65/X/'
s 's/\o145/X/'
s 's/[\x65]/X/'
s 's/\x5b/X/'
s 's/\x2e/X/g'
s 's/\cA/X/'
s 's/e/\cA/'
s 's/e/\a\f\v\r\q/'
s 's/\//|/'
s 's/\\/|/'
s 's/[\]/|/'
s 's/[\\]/|/'
s 's/[\/]/|/'
s 's/[\n]/|/'
s 'N;s/[\n]/|/'
s 's/[^\n]*/|/'
s 's/a\|e/|/g'
s -E 's/a|e/|/g'
s 's/e\+/|/g'
s 's/e\?/|/g'
s -E 's/(e)(.)?/<\2>/g'
s -E 's/(a)|(e)/<\1\2>/g'
s -E 's/((e)|(o))+/<\1\2\3>/g'
s -E 's/(.)\1/<\1>/g'
s 's/\(.\)\1/<\1>/g'
s -E '/(.)\1/!d'
s //p
s /e/s//X/
s '/e/{/o/s//X/}'
s s//X/
s /e/s//X/2
s --posix 'N;N;N'
s --posix 'n;n;n;n;n;p'
s -n
s -x p
s --foo
s -n -e
s -f nofile
s -f scr
s -f scr -e p
s -n -f scr2
s -nf scr2
s -ne p
s -ep
s --expression=p
s --expression p
s --quiet p
s --silent p
s --regexp-extended 's/(e)/X/'
s -r 's/(e)/X/'
s -s '$p'
s -u p
s -z 's/\n/,/g'
s p f1
s p f1 f1
s p nofile
s p f1 nofile f1
s p .
s p -
s p -- f1
s '$p' f1 f1
s -s '$p' f1 f1
s -i p f1
s -i.b p f1
s -i p
s -i p nofile
s -i 2q f1
s -i 2d f1 f3
s -n -i p f1
s -ni p f1
s -i -n p f1
s -in p f1
s --in-place p f1
s --in-place=.k p f1
s -i 'w out' f1
s -i 'w /dev/stdout' f1
s -Ei 's/(o)/X/' f1
s -i p .
s -i p sub/f
s -i.b p sub/f
s '-ibk/*' p sub/f
s -i p -
s -n '/two/,/six/{//!p}'
s -n '2{p;q}'
s -n '/three/{n;p}'
s -n '/three/{N;l}'
s 's/two/2/;s/one/1/;P;D'
s '/three/!s/e/E/g'
s 's/e/E/;s//Q/'
s '/^$/,$d'
s '/^$/{N;d}'
s 's/'"'"'/x/'
s 's/\t/x/'
s 's/ /\t/'
s 's/\s\+/ /g;s/^ //'
s 'y/ /\n/'
s 'y/\n/x/'
s 's/é/x/'
s 's/o/é/g'
s 's/one\|three/\n&/'
s '1~3d'
s '2,4{=;p}'
s '2,4{/e/d}'
s 'a\  two'
s 'a\
  two\
  three'
s '$!{$!N}'
s '$!{$!N};p'
s '1{h;d};x'
s 's/e/a\
b/'
s 's/e/a\
\
b/g'
s 's/[[:space:]]/_/g'
s 's/[[:foo:]]/_/g'
s 's/[[.e.]]/_/g'
s 's/[[=e=]]/_/g'
s 's/[a-c]/_/g'
s 's/[c-a]/_/g'
s 's/[]x]/_/g'
s 's/[^]x]/_/g'
s 's/[x-]/_/g'
s 's/^*/_/'
s 's/\^/_/'
s s/x^/_/
s 's/x$y/_/'
s 's/$/_/'
s 's/\$/_/'
s -E s/x^/_/
s -E 's/a|^o/_/'
s 's/\(^o\)/_/'
s 's/\(o\|^t\)/_/g'
s -E 's/()/_/'
s 's/\(\)/_/'
s -E 's/e+?/_/'
s 's/e\n/_/'
s 's/.\{3\}/_/2'
s 's/\n/_/'
s 's/\/y/_/'
s 's;x/y;\;;'
s 's;e;a\;b;'
s 's e X g'
s saeaXag
s s1e1X1g
s 's
e
X
'
# a first line that begins with #n is -n, whatever follows
s '#name
s/e/X/'
s ' #n
s/e/X/'
s '#N
s/e/X/'
s -e '#n' -e p
for c in 'w x' 'r x' 'W x' 'R x' 's/a/b/w x' p; do s --sandbox "$c"; done
s -u p
s -u -n '2{p;q}'

# links and owners when files are changed in place
echo aaa > real
ln -s real one
ln -s one two
sed -i --follow-symlinks s/a/b/ two; echo "= $?"; cat real; readlink one two
sed -i.bak --follow-symlinks s/a/c/ two; echo "= $?"; cat real real.bak; readlink one two
sed -i s/a/d/ two; echo "= $?"; cat real two; readlink one two
chmod 640 real
chown 12:34 real 2> /dev/null || echo "only root can do that" > /dev/null
before=$(stat -c '%u %g %a' real)
sed -i s/b/e/ real
[ "$before" = "$(stat -c '%u %g %a' real)" ] && echo "mode and owner stay"

# -u: no more is read than is needed, and nothing is held back
seq 5 | (sed -u 2q; cat)
# Waits until something is so: a busy machine may need a moment for it.
soon() { tries=0; until "$@" 2> /dev/null; do [ $tries -lt 200 ] || return 1; sleep 0.1; tries=$((tries+1)); done; }
(echo a; soon test -e go; echo b) | sed -u 's/^/>/' > slow &
soon test -s slow; cat slow; : > go; wait; cat slow
for range in 2,1~3 2,2~3 2,5~0 /3/,1~4 3~3,2~4 0~4,1~3; do echo "$range:" $(seq 12 | sed -n "$range p"); done
# a whole file as one text
seq 60000 | sed ':a;N;$!ba;s/\n/,/g' | wc
seq 60000 | sed -n 'H;${x;s/\n/,/g;p}' | wc
seq 12 | sed 'p;N;N;P;H;x;G;h;s/\n/,/g'
seq 9 | sed -n 'H;g;p;x;G;l'
sed p real > /dev/full; echo "= $?"
chmod 600 real; umask 022; sed -i s/a/b/ real; stat -c %a real
# in place, - is a file like any other
printf 'a\n' > ./-; sed -i s/a/b/ - < real; echo "= $?"; cat ./-; rm ./-
