# What somebody does who has a keyboard and a mouse with Bluetooth, in the machine of osn_bluetooth. The service goes on
# when this has ended.
mkdir -p /run /var/lib/bluetooth
omg-bluetooth --service > /bluetooth.log 2>&1 &
i=0
while [ $i -lt 60 ]; do
    omg-bluetooth 2>/dev/null | grep -q "Bluetooth is on" && break
    sleep 1
    i=$((i + 1))
done
omg-bluetooth
omg-bluetooth pair Mouse
omg-bluetooth pair "Small keyboard"
# The part of it that reads what strangers send: who that is, and whether it has any rights.
for p in /proc/[0-9]*; do
    grep -q -- --worker $p/cmdline 2>/dev/null && grep "^Uid\|^Seccomp:" $p/status
done
