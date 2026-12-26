# images.sh WORKTREE DIR: makes DIR/omg.img and DIR/lin.img, both with the programs in root.tar.gz
set -e; here=$(cd $(dirname $0); pwd); w=$1; d=$2; mkdir -p $d/root; tar xzf $here/root.tar.gz -C $d/root; cp $here/bench.sh $here/serve.sh $d/root/
rm -f $d/lin.img; truncate -s 260M $d/lin.img; mke2fs -q -t ext4 -d $d/root $d/lin.img
cd $w; args=(); while read f; do case $f in ./linit.sh|./bb|./etc/passwd|./etc/group) continue;; esac; args+=(--add "$d/root/$f=${f#./}"); done < <(cd $d/root; find . -type f)
bin/omg tools/os/build_os.omg --size 300 "${args[@]}" $d/omg; rm -f $d/omg.vhd
