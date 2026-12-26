# makes merged files with conflict marks for all files in LISTS
cd /tmp/w/stack; H=origin/claude/project-thread-vhg97a
P="tools/browser tests/browser tests/browser.sh docs/11-browser.md docs/agents/big-programs.md tools/draw tests/draw tests/draw.sh"
for f in $(git -C /tmp/w/psl diff --name-only ac0f1899 c438fa70 -- $P); do
 if ! git cat-file -e c438fa70:$f 2>/dev/null; then echo "mine deleted $f"; continue; fi
 mkdir -p $(dirname $f)
 if ! git cat-file -e HEAD:$f 2>/dev/null; then git show c438fa70:$f > $f; continue; fi
 if git cat-file -e ac0f1899:$f 2>/dev/null; then git show ac0f1899:$f > /tmp/w/j3/b; else : > /tmp/w/j3/b; fi
 git show c438fa70:$f > /tmp/w/j3/o; git show HEAD:$f > /tmp/w/j3/t
 git merge-file -p --diff3 -L MINE -L BASE -L THEIRS /tmp/w/j3/o /tmp/w/j3/b /tmp/w/j3/t > $f 2>/dev/null; n=$(grep -ac '^<<<<<<<' $f)
 [ $n -gt 0 ] && echo "$n $f"
done
