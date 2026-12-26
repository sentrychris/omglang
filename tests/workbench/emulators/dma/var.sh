# tries ppu_catch_up(dma_at + K)
cd /tmp/w/dma
for k in ${1:--2 -1 0 1 2}; do ( mkdir -p v$k; rm -rf v$k/gb; cp -r /home/user/omglang/tools/gb v$k/gb; mkdir -p v$k/lib; cp /home/user/omglang/tools/lib/sum32.omg v$k/lib/; mkdir -p v$k/std; sed -i "s/ppu_catch_up(dma_at)/ppu_catch_up(dma_at + ($k))/" v$k/gb/core.omg; sed "s#/home/user/omglang/tools/gb/core.omg#/tmp/w/dma/v$k/gb/core.omg#" /tmp/w/cb/solo_l.omg > v$k/solo.omg; /home/user/omglang/bin/omg --build v$k/solo.omg v$k/solo >/dev/null ) & done; wait
for k in ${1:--2 -1 0 1 2}; do for g in gb gbc; do echo "$k $g $(bash cmp.sh 1 8 $g v$k/solo | head -1)"; done; done
