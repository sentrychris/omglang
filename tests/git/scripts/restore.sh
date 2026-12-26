git init -q .; mkdir d; echo 1 > a; echo x > d/x; echo z > z; git add .; git commit -qm one
echo 2 > a; echo new > d/new; git rm -q z; git add .; git commit -qm two
git restore
git restore nothere
echo 3 > a; git restore a; git status -s; cat a
echo 3 > a; git add a; git restore --staged a; git status -s
git add a; echo 4 > a; git restore --staged --worktree a; git status -s; cat a
git restore -s HEAD~1 a; git status -s; cat a
git restore -s HEAD~1 .; git status -s; ls -R
git restore -s HEAD~1 --staged .; git status -s
git restore -s HEAD -SW .; git status -s
git restore --overlay -s HEAD~1 .; git status -s
git restore .; git status -s; ls -R
git restore -s nothere a
rm -rf d; git restore d; git status -s
git restore --staged nothere
cd d; git restore -s HEAD~1 .; git status -s; git restore ../a :/; cd ..
git restore --worktree --staged a
git restore --no-worktree a
echo n > nn; git add nn; git restore --staged nn; git status -s
git add nn; git restore -s HEAD -SW nn; git status -s
echo t > 'sp ace'; git add .; git restore --staged .; git status -s
