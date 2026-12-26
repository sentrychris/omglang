dmesg | grep -i "usb\|mt76\|firmware\|phy0" | tail -30
ip link show
iw dev; iw phy | head -40
ip link set wlan0 up
sleep 1
iw dev wlan0 scan | head -60
dmesg | tail -20
