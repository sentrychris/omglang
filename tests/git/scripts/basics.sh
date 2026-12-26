git init
git init
git status
git status -s -b
git log
git commit -m nothing
echo hello > a; mkdir -p d/e; echo x > d/x; echo y > d/e/y; printf 'a\nb\nc\n' > 'b c'; echo é > é
git status
git status -s
git status --porcelain=v2 -b
git status -uall
git add
git add a nothere
git add a
git status
git commit -m "first"
git status
git add .
git status
git commit -m "second

with a body"
git log --stat
echo more >> a; rm d/x; chmod +x d/e/y
git status
git status -s
git status --porcelain=v2
git diff
git add -u -v
git status
git diff --cached
git commit -am third
git log --oneline
git rm a
git status -s
git commit -m "a goes"
git mv 'b c' bc
git mv nothing there
git mv bc d
git status
git commit -m moved -q
git show --stat
git log --format=raw
echo 1 > n1; echo 2 > n2; echo '*.o' > .gitignore; touch q.o; mkdir z; touch z/z.o
git status
git status --ignored
git status -s --ignored
git add q.o
git add -f q.o
git add -A
git status -s
git commit -qm "x" --author="Bob <bob@example.org>" --date="2020-02-02 02:02:02 +0200"
git log -1 --format=fuller
git commit --amend -m "amended"
git commit --amend --no-edit
git commit --amend --reset-author --no-edit
git commit --allow-empty -m empty
git commit -m "nothing here"
git commit --allow-empty-message -m "" --allow-empty
echo 3 > n1
git commit n1 -m "only n1"
echo 4 > n1; echo 5 > n2; git add n2
git commit n1 -m "only n1 again"
git status -s
git commit -m "n2" -s
git log -2
git rm -r d
git rm --cached n1
git status
git rm nothere
echo z >> n2
git rm n2
git rm -f n2
git status -s
git clean
git clean -n
git clean -nd
git clean -ndx
git clean -fdx
ls -A
git reflog
