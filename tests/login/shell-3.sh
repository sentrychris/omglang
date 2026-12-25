# Runs before the requests of shell-3.txt. Nobody could restart the computer until now, so
# nothing is to be started the next time. Now somebody can.
root=${HOME%/home/*}
od -An -tx1 "$root/sys/firmware/efi/efivars/BootNext-8be4df61-93ca-11d2-aa0d-00e098032b8c"
users_test init "$root" > "$root/../init" &
until [ -S "$root/run/init" ]; do sleep 0.05; done
