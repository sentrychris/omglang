# Headphones with Bluetooth in the machine of osn_headphones, and the sound server. There is no other sound card.
mkdir -p /run/pulse /var/lib/bluetooth /var/lib/sound
export PULSE_SERVER=unix:/run/pulse/native
omg-bluetooth --service > /bluetooth.log 2>&1 &
soundd --out /dev/dsp --socket /run/pulse/native --shared --state /var/lib/sound/cards.json > /sound.log 2>&1 &
i=0
while [ $i -lt 60 ]; do
    omg-bluetooth 2>/dev/null | grep -q "Bluetooth is on" && break
    sleep 1
    i=$((i + 1))
done
volume cards
omg-bluetooth pair Headphones
i=0
while [ $i -lt 60 ]; do
    volume cards | grep -q Headphones && break
    sleep 1
    i=$((i + 1))
done
volume cards
tone 400 6000
volume 80
omg-bluetooth
echo "That was all."
