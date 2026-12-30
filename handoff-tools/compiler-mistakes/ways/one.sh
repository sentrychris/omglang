s=$1; T=/tmp/tci/omg; cd /tmp/w/ifc; python3 gen.py $s > r$s.omg; timeout 20 $T --vm r$s.omg > r$s.vm 2>&1; $T --emit-js r$s.omg r$s.js 2>/dev/null; timeout 20 node r$s.js > r$s.jso 2>&1
/tmp/checkedi/omg --build r$s.omg r$s.bin > /dev/null 2>&1; timeout 20 ./r$s.bin > r$s.x64 2>&1; r=$?
bad=""; [ $r -gt 1 ] && bad="exit $r "; for w in x64 jso; do diff <(grep -v '^ \|^Traceback' r$s.vm) <(grep -v '^ \|^Traceback' r$s.$w) > r$s.$w.d || bad="$bad$w "; done
if [ -n "$bad" ]; then echo "$s: $bad$(tail -1 r$s.x64 | cut -c1-100)"; else rm -f r$s.*; fi
