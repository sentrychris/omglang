# trarm.sh MODE OP: are all jumps the same for five secrets? (ARM under QEMU: jumps only, no places in memory)
out=""; for k in 0 1 2 3 4; do out="$out $(setarch -R qemu-aarch64 -d exec,nochain -D /dev/fd/9 ./ct-arm $1 $2 k$k 9>&1 >/dev/null 2>/dev/null | python3 -c "
import sys,hashlib
h=hashlib.md5(); first=None
for l in sys.stdin:
    if l.startswith('Trace'):
        p=int(l.split('/')[1],16)
        if first is None: first=p
        h.update(b'%x '%(p-first))
print(h.hexdigest()[:8])")"; done
n=$(echo $out | tr ' ' '\n' | sort -u | wc -l); echo "arm $1 $2: $n different ($out)"
