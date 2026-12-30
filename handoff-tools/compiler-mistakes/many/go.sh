#!/bin/bash
# go.sh FROM TO [target]: groups of random files, each program alone (machine code and the VM) and out of the common file
T=${TC:-/tmp/wl/bin}/omg; tg=$3; B=/tmp/w/many/r$1; mkdir -p $B; n=0; bad=0; np=0
for s in $(seq $1 $2); do D=$B/g$s; python3 /tmp/w/many/group.py $s $D || continue; cd $D; n=$((n+1)); rm -f all all.exe
 if [ "$tg" = js ]; then :; fi
 $T --build --many list all ${tg:+--target $tg} > build.log 2>&1; br=$?
 [ $br = 0 ] || grep -q "^built" build.log || { alone=0; while read nm f; do $T --build $f one.$nm > one.log 2>&1 || alone=1; done < list; [ $alone = 1 ] || { echo "BUILD $s: $(tail -1 build.log | cut -c1-200)"; bad=$((bad+1)); touch keep; }; [ $alone = 1 ] && { echo "bad program $s: $(tail -1 one.log | cut -c1-160)"; }; [ -e keep ] || rm -rf $D; continue; }
 q=; [ "$tg" = linux-arm64 ] && q=qemu-aarch64
 while read nm f; do np=$((np+1))
  timeout 20 $T $f a b > w.$nm 2> we.$nm; w=$?; timeout 40 $T --vm $f a b > v.$nm 2> ve.$nm; v=$?
  timeout 40 $q ./all $nm a b > m.$nm 2> me.$nm; m=$?
  sed -i '/^    /d;s#File ".*/#File "#;s/IndexError:.*/IndexError/;s/ValueError:.*/ValueError/;s/TypeError:.*/TypeError/;s/KeyError:.*/KeyError/' we.$nm ve.$nm me.$nm
  cmp -s w.$nm v.$nm && [ $w = $v ] && cmp -s we.$nm ve.$nm || { echo "VM $s $nm: exit $w $v $(diff w.$nm v.$nm | head -3 | cut -c1-90 | tr '\n' ' ') $(diff we.$nm ve.$nm | head -4 | cut -c1-90 | tr '\n' ' ')"; bad=$((bad+1)); touch keep; }
  sed -n 2p me.$nm | grep -q 'lib.*top-level' && { sk=$((sk+1)); continue; }   # an import that fails in a try
  cmp -s w.$nm m.$nm && [ $w = $m ] && cmp -s we.$nm me.$nm || { echo "MANY $s $nm: exit $w $m $(diff w.$nm m.$nm | head -3 | cut -c1-90 | tr '\n' ' ') $(diff we.$nm me.$nm | head -4 | cut -c1-90 | tr '\n' ' ')"; bad=$((bad+1)); touch keep; }
 done < list
 cd /tmp; [ -e $D/keep ] || rm -rf $D
done
echo "$n groups, $np programs, $bad bad, ${sk:-0} passed over"
