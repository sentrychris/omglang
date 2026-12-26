cd /tmp/os/wifi/sys; for k in "$@"; do echo "sendkey $k 20" > mon; sleep 0.06; done
