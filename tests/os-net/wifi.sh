# What somebody does who wants into a wireless network, in the machine of osn_wifi. The
# service goes on when this has ended.
mkdir -p /run /var/lib/wifi
omg-wifi --service > /wifi.log 2>&1 &
i=0
while [ $i -lt 60 ]; do
    omg-wifi 2>/dev/null | grep -q " Home " && break
    sleep 1
    i=$((i + 1))
done
echo "not the password" | omg-wifi join Home
echo "a good password" | omg-wifi join Home
# The part of it that reads what strangers send: who that is, and whether it has any rights.
for p in /proc/[0-9]*; do
    grep -q -- --station $p/cmdline 2>/dev/null && grep "^Uid\|^Seccomp:" $p/status
done
