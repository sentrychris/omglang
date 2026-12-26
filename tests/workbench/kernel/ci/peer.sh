# peer.sh WORKTREE DIR build|run NAME CARD OPTIONS [ARGS]: one of the hostile networks of os-net alone
T=$1; OSN_W=$2; W=$3; shift 3; mkdir -p $OSN_W; cd $T
OSN_QEMU=qemu-system-x86_64; OSN_TIMEOUT=60; REPO_ROOT=$T
eval "$(sed -n '/^osn_wait()/,/^}/p;/^osn_peer()/,/^}/p;/^osn_run()/p' tests/os-net.sh)"
if [ $W = build ]; then
  bin/omg --build tools/os/build_os.omg $OSN_W/build_os >/dev/null; rm -rf $OSN_W/kernel; cp -r tools/os/kernel $OSN_W/kernel; $OSN_W/build_os $OSN_W/omgos | tail -1
  for n in "$@" usb_adapter; do bin/omg --build tests/os-net/$n.omg $OSN_W/$n | tail -1; done
else osn_peer "$@"; r=$(osn_run "$1" "$2"); grep -c "^ok" $r.out; grep "FAIL\|done" $r.out; fi
