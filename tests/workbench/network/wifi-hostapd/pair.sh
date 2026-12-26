# pair.sh TAG PORT SECONDS KIND [adapter options]: access point and Linux station at once; KIND is open, psk, sae
T=$1 P=$2 S=$3 K=$4; shift 4; cd /tmp/os/wifi
WMM="wmm_enabled=1
ieee80211n=1"
case $K in
open) X="$WMM";;
psk) X="wpa=2
wpa_key_mgmt=WPA-PSK
wpa_passphrase=a secret for the test
rsn_pairwise=CCMP
$WMM";;
sae) X="wpa=2
wpa_key_mgmt=SAE
wpa_passphrase=a secret for the test
rsn_pairwise=CCMP
ieee80211w=2
$WMM";;
both) X="wpa=2
wpa_key_mgmt=WPA-PSK SAE
wpa_passphrase=a secret for the test
rsn_pairwise=CCMP
ieee80211w=1
$WMM";;
esac
bash bench/ap.sh $P $S ap$T "$X" > /dev/null 2>&1 &
[ -n "$ONLYAP" ] && { wait; exit; }
bash bench/sta.sh $P $((S-5)) sta$T run/s2$K.sh quiet "$@"; wait
echo "== $T $K"; tail -3 run/sta$T.air; grep -a "www/big" run/ap$T.log;  sed -n '/^lease/,/^Station/p' run/sta$T.log | grep -a "lease\|loss\|real\|big"
