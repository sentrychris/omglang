# stopper.sh DIR SECONDS: stops the programs of DIR (the test's side of the network) at random moments
end=$((SECONDS + $2))
while [ $SECONDS -lt $end ]; do
  for p in $(pgrep -f "^$1/(peer_|tmp_)"); do
    if [ $((RANDOM % 6)) = 0 ]; then (kill -STOP $p; sleep 0.$((RANDOM % 9 + 1)); kill -CONT $p) 2>/dev/null & fi
  done
  sleep 0.5
done
wait
