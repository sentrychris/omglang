#!/usr/bin/env bash
# The JavaScript engine beside Node: scripts made up at random have to print the same.
#   tests/browser/node/run.sh KIND FROM TO [COUNT]
# KIND is programs, calls, objects, things, dates, written or read (see the head of
# each .js here), FROM and TO are seeds, COUNT is how many cases a script has (300).
# It prints the cases that differ, and leaves the scripts and both answers in
# $TMPDIR/beside-node/KIND.
# Not part of the suites: an odd seed can hit what Node does in its own way.
cd "$(dirname "$0")/../../.." || exit 1
[ $# -ge 3 ] || { sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 1; }
kind=$1 from=$2 to=$3 count=${4:-300}
dir=${TMPDIR:-/tmp}/beside-node/$kind
mkdir -p "$dir"
engine=$dir/engine
bin/omg --build tools/browser/js/run.omg "$engine" > /dev/null || exit 1
export TZ=UTC
bad=0
for seed in $(seq "$from" "$to"); do
    f=$dir/$seed
    node "tests/browser/node/$kind.js" "$seed" "$count" > "$f.js"
    # as a script and not as a module, as the engine takes it
    timeout 100 node -e 'process.on("unhandledRejection", () => {});
        require("vm").runInThisContext(require("fs").readFileSync(process.argv[1], "utf8"))' "$f.js" > "$f.node" 2>&1
    timeout 100 "$engine" "$f.js" > "$f.omg" 2>&1
    cmp -s "$f.node" "$f.omg" && continue
    # A case is a line, or what stands between two lines with ==.
    awk -v seed="$seed" '
        function done(    a, b, n, i) {
            if (key != "" && file == 1) want[key] = text
            else if (key != "" && want[key] != text) {
                split(want[key], a, "\n"); n = split(text, b, "\n")
                for (i = 1; i < n && a[i] == b[i]; i++);
                print "seed " seed ", " key "\n   node " substr(a[i], 1, 150) "\n   here " substr(b[i], 1, 150)
            }
            key = ""
        }
        FNR == 1 { done(); file++; blocks = /^== / }
        blocks && !/^== / { text = text $0 "\n"; next }
        { done(); key = blocks ? $0 : "line " FNR; text = blocks ? "" : $0 }
        END { done() }' "$f.node" "$f.omg" > "$f.differs"
    cat "$f.differs"
    bad=$((bad + $(grep -c '^seed' "$f.differs")))
done
echo "$(((to - from + 1) * count)) cases, $bad differ"
