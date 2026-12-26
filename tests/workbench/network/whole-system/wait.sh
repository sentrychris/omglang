# wait.sh LOG REGEX SECONDS
for i in $(seq $(( $3 * 5 ))); do grep -q -e "$2" "$1" && exit 0; sleep 0.2; done; echo "never: $2"; exit 1
