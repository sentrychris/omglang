# pair2.sh TAG PORT SECONDS KIND SCRIPT [options]: hostapd, and our driver on Linux with the imitated adapter
T=$1 P=$2 S=$3 K=$4 X=$5; shift 5; cd /tmp/os/wifi
ONLYAP=1 bash bench/pair.sh $T $P $S $K &
bash bench/our.sh $P $((S-5)) our$T $X quiet "$@"; wait
tail -4 run/our$T.air; sed 's/\r//' run/our$T.log | tail -${LINES_MAX:-40}; grep -a "www/big" run/ap$T.log | cut -c1-32
