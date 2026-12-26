# make.sh [WORKTREE]: the disks for Linux (lin.img) and for OMG OS (omg.img)
cd /tmp/os/real; cp real.sh py.py t/; cp x/linit.sh t/; cp /usr/bin/busybox t/busybox 2>/dev/null || cp root/usr/bin/busybox t/busybox; sed -i 's#/usr/bin/bash /bench.sh "$PART" "$PASSES"#/usr/bin/bash /real.sh ${PART//,/ }#' t/linit.sh
mkdir -p t/var/empty t/run/sshd
[ -n "$1" ] || { rm -f lin.img; truncate -s 500M lin.img; mke2fs -q -t ext4 -d t lin.img; exit; }
cd $1; args=(); while read f; do case $f in ./linit.sh|./busybox) continue;; esac; args+=(--add "/tmp/os/real/t/$f=${f#./}"); done < <(cd /tmp/os/real/t; find . -type f)
/tmp/os/term/bin/omg tools/os/build_os.omg --size 400 "${args[@]}" /tmp/os/real/${OUT:-omg} > /tmp/os/real/omg.build 2>&1; tail -1 /tmp/os/real/omg.build; grep -q Outputs /tmp/os/real/omg.build || exit 1; rm -f /tmp/os/real/${OUT:-omg}.vhd
