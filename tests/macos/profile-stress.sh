#!/bin/bash
# A signal inside a library used to end the program, sometimes before
# its first line of output. Check every exit, report and byte written.
set -eu
omg=${OMG_NATIVE:-bin/omg}
count=${1:-1000}
[[ $count =~ ^[1-9][0-9]*$ ]] || exit 2
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

printf ';;;omg\nsleep_ms(2)\nemit "slept"\n' > "$work/wait.omg"
printf 'slept\n' > "$work/wait.expected"
cat > "$work/write.omg" <<'EOF'
;;;omg
alloc line := bytes_to_string(bytes_repeat(120, 1023))
for i in 0..256 { emit line }
EOF
awk 'BEGIN { for (i=0;i<1023;i++) line=line "x"; for (i=0;i<256;i++) print line }' > "$work/write.expected"

for name in wait write; do
    for ((i=1; i<=count; i++)); do
        if ! "$omg" --profile "$work/$name.omg" > "$work/out" 2> "$work/report" ||
            ! cmp "$work/$name.expected" "$work/out" ||
            ! grep -q ' samples' "$work/report"; then
            echo "$name failed on profile $i of $count" >&2
            cat "$work/report" >&2
            exit 1
        fi
    done
done
