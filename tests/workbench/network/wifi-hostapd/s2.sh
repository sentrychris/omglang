dmesg | grep -c "WARNING"
ip link set wlan0 up
cat > /tmp/w.conf <<X
ctrl_interface=/var/run/w
network={
  ssid="omgnet"
  @NET@
}
X
wpa_supplicant -t -i wlan0 -c /tmp/w.conf > /tmp/w.log 2>&1 &
udhcpc -i wlan0 -n -q -t 12 -T 1 -s /t/udhcpc.sh
ip addr show wlan0
iw dev wlan0 link
ping -c 5 -i 0.3 192.168.77.1
time wget -q -O /tmp/big http://192.168.77.1/big; md5sum /tmp/big
iw dev wlan0 station dump
cat /tmp/w.log
dmesg | tail -20
