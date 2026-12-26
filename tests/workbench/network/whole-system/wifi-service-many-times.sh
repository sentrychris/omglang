# go.sh N: the service's part of tests/wifi.sh by itself, in directory N, with times
cd /tmp/os/wf; WF_W=/tmp/os/wifi/hang/$1; rm -rf "$WF_W"; mkdir -p $WF_W/root/run; cp /tmp/os/wifi/hang/omg-wifi /tmp/os/wifi/hang/serving $WF_W
python3 -I - > $WF_W/part.sh <<'P'
s=open('/tmp/os/wf/tests/wifi.sh').read()
a=s.index('wf_do() {'); b=s.index('assert_eq "what it says, and to whom"')
print(s[a:b])
P
export WF_W; T0=$(date +%s%N); . $WF_W/part.sh
echo "$1: $(( ($(date +%s%N) - T0) / 1000000 )) ms, $(diff tests/wifi/service.expected $WF_W/service.out | wc -l) lines differ"
