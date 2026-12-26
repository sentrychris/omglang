W="wmm_enabled=1
ieee80211n=1"
R="wpa=2
rsn_pairwise=CCMP
wpa_passphrase=a secret for the test
wmm_enabled=1
ieee80211n=1"
GET='curl -s -m 20 -o run/big$T -w "%{speed_download} bytes/s %{size_download}\n" http://192.168.77.1/big; md5sum run/big$T | cut -c1-32'
