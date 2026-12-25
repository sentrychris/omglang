# find. In which order a folder lists its files is up to the system, so all is
# sorted.
f() { printf '%s\n' "\$ find $*"; find "$@" > "$HOME/said"; local code=$?; sort "$HOME/said"; echo "= $code"; }
mkdir -p tree/a/b/c tree/empty tree/.hidden 'tree/with space'
cd tree
printf 'x' > a/one.txt
printf 'yy' > a/b/two.TXT
printf '%600s' '' > a/b/c/three.c
printf '%5000s' '' > .hidden/four
printf '' > zero
printf 'z' > 'with space/f v'
printf 'z' > "$(printf 'with space/n\nl')"
ln -s a/one.txt link
ln -s a dirlink
ln -s nowhere broken
ln -s ../a a/b/up
chmod 755 a/b/two.TXT
chmod 600 zero
chmod 4711 a/b/c/three.c
touch -d '2001-02-03 04:05' a/one.txt
touch -d '3 days ago' zero
touch -d '2 hours ago' .hidden/four
touch -d '2001-02-03' .hidden

f
f .
f a zero
f a/ -name '*.txt'
f . -iname '*.txt'
f . -path '*b*'
f . -ipath './A/*'
f . -not -name '*e*'
f . ! -name '*e*' -type f
f . -type d
f . -type l
f . -type f,l
f . -xtype l
f . -xtype d
f -L . -type l
f -L . -maxdepth 2 -type f
f -H dirlink -maxdepth 1
f dirlink
f dirlink/ -maxdepth 1
f . -maxdepth 1
f . -mindepth 3
f . -mindepth 1 -maxdepth 1 -type d
f . -maxdepth 0
f . -empty
f . -size 0
f . -size 1
f . -size 1c
f . -size -2
f . -size +1k
f . -size +599c -size -601c
f . -type f -size 5k
f . -perm 600
f . -perm -111 -type f
f . -perm /4000
f . -perm u+x,g=x,o=x -type f
f . -perm -u=s
f . -links 2 -type f
f . -samefile a/one.txt
f . -newer a/one.txt -type f
f . -newermt '2001-02-04' -type f
f . -not -newermt '2001-02-04'
f . -mtime +2 -type f
f . -mtime 3 -type f
f . -mtime -1 -name four
f . -mmin +100 -mmin -200 -type f
f . -regex '.*/t.*'
f . -regex './[a-z]/[^/]*'
f . -regextype posix-extended -regex '.*/(one|two)\..*'
f . -iregex '.*TXT'
f . -lname 'a*'
f . -name a -prune -o -print
f . -name a -prune -o -type f -print
f . -type f -name 'o*' -o -type d -name 'b'
f . '(' -name one.txt -o -name zero ')' -print
f . -name one.txt , -name zero
f . -name one.txt -a -type d
f . -false -o -name zero
f . -true -name zero
f . -depth -name 'b*'
f a -printf '%p %f %h %P %H %d %s %m %M %y %l %n\n'
f . -name '*.txt' -printf '%TY-%Tm-%Td %TH:%TM %Ty|%10f|%-10f|%5s|%05m\n'
f . -name 'li*' -printf '%p -> %l %y %Y\n'
f . -type f -printf '%k %b\n' | head -n 0
f . -name zero -printf 'a\tb\\c\101%%\n'
f . -name zero -printf '%u %g\n' | head -n 0
f . -name '*space' -exec echo '{}' ';'
f . -name '*.txt' -exec echo found '{}' and '{}{}' ';'
f . -type f -name 't*' -exec echo '{}' ';' -print
f . -name zero -exec false ';' -print
f . -name zero ! -exec false ';' -print
f . -name zero -exec echo '{}' +
f a/one.txt zero -exec echo x '{}' +
f . -name one.txt -execdir echo '{}' ';'
f . -name one.txt -exec nosuch '{}' ';'
f . -name zero -ok echo '{}' ';' < /dev/null
f . -type f -print0 | tr '\0' '\n' | head -n 0
find . -name 'n*' -print0 | tr '\0' ';'; echo
find . -name 'zero' -quit; echo "= $?"
find . -name 'zero' -print -quit; echo "= $?"
f nofile
f nofile zero
f . -nosuch
f . -name
f . -maxdepth x
f . '(' -name x
f . -name x ')'
f . -size x
f . -type q
f . -name '[a-' -print
f . -name '\*'
f . -name '?'
f . -name '[!a-y]*' -maxdepth 1
f . -perm 9
f . -exec echo
f . -user nosuchuser
f . -name zero -ls | tr -s ' ' | cut -d ' ' -f 3
f . -name zero -fprint ../list; cat ../list
f . -name zero -fprintf ../list '%f\n'; cat ../list
f . -name 'z*' -delete
f . -name 'z*'
f empty -delete
f a/b -delete
f a
f . -xdev -name one.txt
# a ^ that is only a letter
mkdir signs
touch 'signs/^x' signs/ax signs/bx 'signs/]x' 'signs/-x' 'signs/[x'
for g in '[\^a]*' '[a\^]*' '[^\^a]*' '[!^a]x' '[]\^]x' '[\^]x' '[\^\]]x' '[\^\-a]x' '[\]a]x' '[\[a]x'; do f signs -name "$g"; done
# names that are no UTF-8
mkdir odd
touch "$(printf 'odd/x\377y.o')" "$(printf 'odd/\303.o')" 'odd/é.o' odd/z
for g in '*.o' '?.o' 'x?y.o' "$(printf 'x\377*')" 'é*' '[!x]*.o'; do f odd -name "$g" | cat -v; done
f odd ! -name '*.o'
# a folder that is another one when its files are to be removed
mkdir -p swap/d other
touch swap/d/f other/f
printf 'mv swap/d swap/gone\nln -s ../other swap/d\n' > swap.sh
find swap -depth -name f -exec /bin/bash swap.sh \; -delete 2> /dev/null
ls other
cd ..
