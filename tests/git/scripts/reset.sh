git init -q .; mkdir d; echo 1 > a; echo x > d/x; echo z > z; git add .; git reset
git status -s; git add .; git reset a; git status -s; git add .
git reset --soft HEAD
git commit -qm one
echo 2 > a; echo new > d/new; git rm -q z; git add .; git commit -qm two
echo 3 > a; git commit -qam three
git reset HEAD~1
git status -s
git reset --hard
git reset --hard HEAD~1
git status -s
git reset --hard @{1}
git log --oneline
git reset --soft HEAD~1
git status -s
git reset --hard ORIG_HEAD
echo 4 > a; git add a; echo 5 > a
git reset
git status -s
git add a; git reset -q; git status -s
git add a; git reset -- a
git add a; git reset HEAD a d
git add a; git reset nothere
git reset nothere --
git reset -- nothere
git reset --hard -- a
git reset --soft a
git reset --mixed a
git reset HEAD~1 -- .
git status -s
git reset --hard
echo k > z2; git add z2; git reset --keep HEAD~1
git status -s
git reset --hard ORIG_HEAD
echo local > d/x; git reset --keep HEAD~1; git status -s
git reset --keep HEAD@{1}
echo local > a; git reset --keep HEAD~1; git status -s
git reset --hard
echo m > a; git add a; echo local > d/x; git reset --merge; git status -s; cat a d/x
echo m > a; git add a; echo m2 > a; git reset --merge; git status -s
git reset --hard HEAD
git reset -N HEAD~1; git status -s
git reset --hard HEAD@{1}
git reset --merge --hard
git reset --hard HEAD~1 -- x
git log -g --format='%gd %gs' | cat
cd d; echo q > x; git add x; git reset x; git reset --hard; cd ..
git reset main~1 --hard
git reset -q --hard main@{1}; git status
git clone -q --bare . b.git; cd b.git; git reset; git reset --hard; git reset --soft HEAD~1; cd ..
rm -rf b.git
