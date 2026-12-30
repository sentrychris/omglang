#!/usr/bin/env bash
# run.sh RUNNER SHIM NAME [PATTERNS]: BoringSSL's tests of TLS against std/tls.
# RUNNER is ssl/test/runner of BoringSSL's sources, where `go test -c` has made runner.test, SHIM is shim.omg
# as a program (bin/omg --build shim.omg shim), NAME.json and NAME.log get the results.
set -eu
shim=$(realpath "$2") out=$(realpath -m "$3")
cd "$1"
timeout 110 ./runner.test -shim-path "$shim" -allow-unimplemented -loose-errors -skip '*DTLS*;*QUIC*' -test "${4:-}" \
    -json-output "$out.json" -num-workers 4 -idle-timeout 6s > "$out.log" 2>&1 || true
python3 -c "
import collections, json, sys
print(collections.Counter(v['actual'] for v in json.load(open(sys.argv[1]))['tests'].values()))" "$out.json"
