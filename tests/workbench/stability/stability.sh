say() { echo "test: $*" > /dev/kmsg; }
rec() { echo "ST $*" > /dev/kmsg; }
CSV=/check/stability.csv
APPS="calculator"
CYCLES=80
pc() { ps -e -o pid=,comm= 2>/dev/null | awk -v c="$1" '$2==c{print $1; exit}'; }
rss() { awk '/VmRSS/{print $2}' /proc/$1/status 2>/dev/null; }
nproc_() { ps -e -o pid= 2>/dev/null | wc -l; }
memfree() { awk '/MemFree/{print $2}' /proc/meminfo 2>/dev/null; }
sample() { local S=$(pc omg-desktop) H=$(pc omg-shell)
  echo "$1,$(rss $S),$(rss $H),$(memfree),$(nproc_)" >> $CSV; }

until grep -q -e 'textbox "Password" \[focused\]' -e 'dialog "Welcome"' /tmp/said-desktop 2>/dev/null; do sleep 0.2; done
say login
until grep -q 'button "Programs"' /tmp/said-ada 2>/dev/null; do sleep 0.2; done
say desktop
sleep 1
echo "tag,srv_rss,shl_rss,memfree,proc" > $CSV
sample baseline
n=0
for app in $APPS; do
  for c in $(seq $CYCLES); do
    n=$((n+1))
    arg=""; [ "$app" = edit ] && arg="/home/ada/fixed.txt"
    ada() { /check/as 1000 1000 27,29 "$@"; }
    ada /bin/$app $arg >/dev/null 2>&1 &
    for t in $(seq 60); do [ -n "$(pc $app)" ] && break; sleep 0.1; done
    sleep 1.2
    ap=$(pc $app)
    if [ -n "$ap" ]; then
      kill $ap 2>/dev/null
      for t in $(seq 50); do [ -z "$(pc $app)" ] && break; sleep 0.1; done
      ap=$(pc $app); [ -n "$ap" ] && kill -9 $ap 2>/dev/null
    fi
    for q in $(ps -e -o pid=,comm= 2>/dev/null | awk '$2=="as"{print $1}'); do kill $q 2>/dev/null; done
    sleep 0.3
    left=$(ps -e -o comm= 2>/dev/null | grep -cx "$app")
    sample "$app.$c"
    [ $((n % 10)) -eq 0 ] && rec "n=$n srv=$(rss $(pc omg-desktop)) shl=$(rss $(pc omg-shell)) free=$(memfree) proc=$(nproc_) left=$left"
  done
done
sample final
say stability-done
sleep 1
poweroff
