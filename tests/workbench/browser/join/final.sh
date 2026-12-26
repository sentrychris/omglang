# final.sh BASE DEST: lays the joined browser work over DEST's tree (3-way, base = the languages branch it was joined with)
cd /tmp/w/join; B=$1; D=$2; J=HEAD
{ echo tools/draw/truetype.omg; cat /tmp/w/j3/mine-out.txt | grep -v 'docs/adr/README\|0023'; git diff --name-only $B $J -- tools/browser tests/browser; } | sort -u > /tmp/w/j3/all.txt
n=0; c=0
while read -r f; do
  [ "$f" = docs/adr/0041-a-window-is-a-program.md ] && continue
  if ! git cat-file -e $J:"$f" 2>/dev/null; then rm -f "$D/$f"; continue; fi
  if ! git cat-file -e $B:"$f" 2>/dev/null; then
    mkdir -p "$D/$(dirname "$f")"; git show $J:"$f" > "$D/$f"; n=$((n+1)); continue; fi
  [ "$(git rev-parse $B:"$f")" = "$(git rev-parse $J:"$f")" ] && continue
  if [ "$(git rev-parse $B:"$f")" = "$(git hash-object "$D/$f")" ]; then git show $J:"$f" > "$D/$f"; n=$((n+1)); continue; fi
  git show $B:"$f" > /tmp/w/j3/m.base; git show $J:"$f" > /tmp/w/j3/m.mine
  git merge-file -L MAIN -L BASE -L MINE "$D/$f" /tmp/w/j3/m.base /tmp/w/j3/m.mine || { c=$((c+1)); echo "conflict $f"; }
  n=$((n+1))
done < /tmp/w/j3/all.txt
echo "$n files, $c with conflicts"
