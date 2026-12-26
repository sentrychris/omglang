# disk.sh WORKTREE OUT: a disk with the kernel of WORKTREE, Ubuntu's small programs and those of the folders
W=$1 OUT=$2; T=/tmp/os/real/t; A=/tmp/os/ftest/add
mkdir -p $A/usr/bin $A/usr/lib/x86_64-linux-gnu $A/usr/lib/openssh
for p in mawk diff pgrep pkill paste mkfifo rmdir mv; do cp -L $(type -P $p) $A/usr/bin/$p; for l in $(ldd $(type -P $p) | awk '/=> \//{print $3}'); do cp -L $l $A/usr/lib/x86_64-linux-gnu/; done; done
cp $A/usr/bin/mawk $A/usr/bin/awk; cp /usr/lib/openssh/sftp-server $A/usr/lib/openssh/
for l in $(ldd /usr/lib/openssh/sftp-server | awk '/=> \//{print $3}'); do cp -L $l $A/usr/lib/x86_64-linux-gnu/; done
args=()
add() { while read -r f; do args+=(--add "$1/$f=${f#./}"); done < <(cd $1; find . -type f "${@:2}"); }
add $A
while read -r f; do [ -e "$A/$f" ] || args+=(--add "$T/$f=${f#./}"); done < <(cd $T; find ./lib64 ./bin ./usr/bin/{bash,sh,cat,ls,sleep,head,tail,wc,seq,timeout,cmp,md5sum,env,mkdir,rm,cp,dd,date,tr,cut,sort,grep,sed,chmod,stat,touch,mktemp,uname,find,xargs,uniq,tee,readlink,dirname,basename,echo,ps,id,od} ./usr/lib/x86_64-linux-gnu -type f 2>/dev/null | grep -v "gconv\|/perl")
for f in /tmp/os/ftest/bin/*; do args+=(--add "$f=fbin/$(basename $f)"); done
args+=(--add /tmp/os/ftest/mount=bin/mount --add /tmp/os/ftest/mount=bin/umount --add /tmp/os/fclean/tests/folders/mounted.sh=mounted.sh --add /tmp/os/ftest/in.sh=in.sh --add /tmp/os/ftest/dbg.sh=dbg.sh)
for f in ${MORE:-}; do args+=(--add $f); done
cd $W; /tmp/os/term/bin/omg tools/os/build_os.omg --size 500 "${args[@]}" $OUT > $OUT.build 2>&1; tail -1 $OUT.build; unlink $OUT.vhd
