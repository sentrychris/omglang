# par.sh NAME...: comparison programs against their expected output, three at a time
cd /tmp/os/tun
one() { W=${WT:-/tmp/os/tcpc} bash /tmp/os/real/tk/reg.sh $1 2>&1 | tail -1; }
export -f one
printf '%s\n' "$@" | xargs -P 3 -I{} timeout 100 bash -c 'one {}'
