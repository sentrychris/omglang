# chmod, stat, chown, chgrp and env
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
m() { chmod 644 file; chmod 755 dir; printf '%s\n' "\$ chmod $*"; chmod "$@"; echo "= $? $(stat -c %a file) $(stat -c %a dir)"; }
umask 022
echo text > file
mkdir -p dir/sub
echo x > dir/sub/f
ln -s file link
ln -s nowhere broken
ln -s dir way
echo "-- chmod"
for mode in 600 0777 4755 7 1777 02755 00755 u+x go-r a=r = +x -r u=rwx,g=rx,o= g=u o=g u=g+x a+X ug+s +t o+t,g-w u+x-r a=rwx,u-s,o=u u+rw,g+ X 888 u+q 77777 '' u, ,u+x u+x, a+; do m "$mode" file dir; done
m -w file
m -rwx file
m -v 600 file
m -v 644 file
m -c 600 file
m -c 644 file
m -v u+x link
m 600 nofile
m -f 600 nofile
m -v 600 nofile
m 600 broken
m --reference=dir file
m --reference=nofile file
m 600
m
t chmod -R u=rwX,go= dir
t stat -c '%a %n' dir dir/sub dir/sub/f
t chmod -Rv 755 dir
t chmod -Rc a-x,u+X dir
t chmod -R 755 way
t stat -c '%a %n' dir dir/sub dir/sub/f
chmod 644 file

echo "-- stat"
touch -d '2001-02-03 04:05:06.789' file
t stat -c '%n %N %s %F %a %A %f %h' file dir link broken /dev/null
t stat -L -c '%n %N %s %F %a %A' link way
t stat -c '%y|%Y|%.2Y|%.0Y|%x' file | cut -d '|' -f 1-4
t stat -c '%t %T %r %Hr %Lr %R' /dev/null file
t stat -c '[%10s][%-10s][%010s][%5n][%.2n][%-6a][%#a][%#f][%+Y]' file
t stat --printf '%s\t%a\n\x41\102\\\q' file; echo
t stat -c 'a\tb %% %q' file
t stat -c '%m' /proc/self/status
t stat -f -c '%n %T' /proc
t stat -c '%u %g %U %G' /
line=$(printf 'new\nline')
touch "it's" 'two words' "$line" '$x' 'x"y'\''z' -- '--'
t stat -c %N -- "it's" 'two words' "$line" '$x' 'x"y'\''z' --
t stat nofile file -c %n
t stat -L -c %n broken
t stat
t stat -c '%5%' file
stat file | head -n 2
stat file | sed -n 's/^Modify/&/p; s/^Access: (.*-rw.*)  Uid.*/mode/p'
stat link | head -n 1
stat -t file | cut -d ' ' -f 1,2,13

echo "-- chown and chgrp"
# without rights files can only be given to whom they belong
me=$(stat -c %u file) us=$(stat -c %g file) name=$(stat -c %U file) group=$(stat -c %G file)
hide() { sed 's/retained as .*:.*/retained as USER:GROUP/; s/retained as [^:]*$/retained as NAME/'; }
chown "$me" file; echo "= $?"
chown "$me:$us" file; echo "= $?"
chown ":$us" file; echo "= $?"
chown "+$me:+$us" file; echo "= $?"
chown -v "$name" file | hide
chown -v "$name:$group" file link | hide
chown -Rv "$name" dir | hide
chown -c "$name" file
chown -v --reference=dir file | hide
chown -v --from="$me:$us" "$me" file | hide
chown -h "$me" broken; echo "= $?"
chown "$me" broken; echo "= $?"
chgrp "$us" file; echo "= $?"
chgrp -v "$group" file | hide
t chown : file
t chown nosuchuser file
t chown 0:nosuchgroup file
t chown 1: file
t chown 4294967295 file
t chown "$me" nofile 2> /dev/null | tail -n 1
t chown
t chgrp nosuchgroup file
t chgrp x
t chown -R --dereference 0 dir

echo "-- env"
export ONE=1 TWO='2 3'
unset HOME PATH_X
t env -i
t env -i A=1 B='x y'
t env -i A=1 A=2
env -u ONE | grep -c '^ONE='
env ONE=x | grep '^ONE='
t env -i A=b /bin/sh -c 'echo $A'
t env ONE=5 /bin/sh -c 'echo $ONE $TWO'
t env -u TWO /bin/sh -c 'echo $ONE $TWO.'
t env - X=y | cat
t env -i -0 A=1 B=2 | tr '\0' ';'
t env -C dir /bin/sh -c 'echo ${PWD##*/}'
t env -C nofile true
t env nosuchprogram
t env ./file
t env /bin/sh -c 'exit 7'
t env -S 'A=1 /bin/sh -c "echo \$A  x"'
t env -S '-i A=${ONE} B=\x41 "C=a b"'
t env -i -S "A='a b' B=a\\_b"
t env -q
t env -u
t env -u A=B true
