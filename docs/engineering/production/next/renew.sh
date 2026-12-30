# renew.sh OMG: eight changes of version in 12 s while orders come, over kept and over new connections
cd ~/work/guard; export NO_PROXY=127.0.0.1,localhost; $1 --build s.omg svc > /dev/null || exit 1
./svc 18900 200 > s.out 2>&1 & S=$!
sleep 1; L=~/work/load/load
$L -d 13s -c 60 -rate 4000 -url http://127.0.0.1:18900/order -post 'x{n}' > kept.txt 2>&1 &
A=$!; $L -d 13s -c 20 -rate 400 -fresh -url http://127.0.0.1:18900/order -post 'x{n}' > new.txt 2>&1 & B=$!
sleep 0.7; for i in 1 2 3 4 5 6 7 8; do kill -HUP $S; sleep 1.4; done
wait $A $B; cat kept.txt new.txt | cut -c1-200; kill $S; wait $S; echo "ended with $?"; sort s.out | uniq -c | sort -rn | cut -c1-160 | head -12
