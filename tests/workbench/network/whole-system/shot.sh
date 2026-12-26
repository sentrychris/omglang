cd /tmp/os/wifi/sys; echo "screendump $PWD/s.ppm" > mon; sleep 1; python3 -I -c "
from PIL import Image; Image.open('/tmp/os/wifi/sys/s.ppm').save('/tmp/os/wifi/sys/$1.png')"
