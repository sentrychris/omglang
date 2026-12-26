# reg.sh NAME...: each against its .expected
cd /tmp/os/real/tk
for n in "$@"; do e=${W:-/tmp/os/tcpc}/tests/os-net/$n.expected; [ -f $e ] || e=${W:-/tmp/os/tcpc}/tests/fixtures/os/$n.expected
  tag=$(tail -1 $e | cut -d' ' -f1); cp $e $n.l; ENDS="$(tail -1 $e | cut -c1-12)" PRE=2 bash omg.sh $n $tag 60 > $n.d 2>&1; echo "$n: $(head -1 $n.d) $(grep -c '^[<>]' $n.d)"; done
