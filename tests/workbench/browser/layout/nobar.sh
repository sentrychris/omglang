# the browser without bars that can be pressed, for wheel.sh (Chromium has none here)
rm -rf /tmp/w/nobar; mkdir -p /tmp/w/nobar; cd /tmp/w/psl; cp -r tools std bin /tmp/w/nobar/ 2>/dev/null; cd /tmp/w/nobar
sed -i 's/^    alloc bar := x < W - SB ? bar_at(x, y) : false/    alloc bar := false/' tools/browser/browser.omg; grep -c "alloc bar := false" tools/browser/browser.omg
bin/omg --build tools/browser/browser.omg /tmp/w/svg/browser-nobar
