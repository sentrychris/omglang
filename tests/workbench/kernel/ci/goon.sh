# goon.sh WORKTREE: go on with a rebase, joining conflicts by words where that is certain
cd $1
for k in $(seq 200); do
  [ -d "$(git rev-parse --git-path rebase-merge)" ] || { echo "rebase is done"; git log --oneline -1 | cat; exit 0; }
  u=$(git diff --name-only --diff-filter=U)
  for f in $u; do [ "$f" = tests/os-boot.sh ] && [ -n "${NUM:-}" ] && python3 /tmp/os/numbers.py $f $NUM; echo "--- $f at $(git log -1 --format=%h\ %s REBASE_HEAD)"; if grep -q '^<<<<<<< ' $f; then python3 /tmp/os/three.py $f || exit 1; fi; git add $f; done
  GIT_EDITOR=true git rebase --continue > /tmp/os/goon.out 2>&1 || true
  [ -z "$(git diff --name-only --diff-filter=U)" ] && [ -d "$(git rev-parse --git-path rebase-merge)" ] && { tail -5 /tmp/os/goon.out; exit 1; }
done
