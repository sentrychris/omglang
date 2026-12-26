git init -q .; mkdir d; echo 1 > a; echo x > d/x; echo z > z; git add .; git commit -qm one
echo 2 > a; git commit -qam two; git tag t2
echo 3 > a; echo n > n; git add .; git commit -qm three
git checkout
git checkout -b topic HEAD~1
git checkout -b topic
git checkout nothere
git checkout nothere --
git checkout -- nothere
git checkout main
git checkout main
git checkout -
git checkout -
git log -g --format='%gd %gs'
git checkout t2
git checkout HEAD~1
git checkout main
git checkout --detach
git checkout -q main
echo local >> z
git checkout topic
git status -s
git checkout main
echo local >> a
git checkout topic
git status -s
git checkout -m topic
git status
cat a
git diff
git checkout -f topic
git status -s
git checkout -f main
echo n2 > untracked; git checkout topic; echo mine > n
git checkout main
rm n; git checkout main
rm untracked
echo 5 > a; git add a; echo 6 > a
git checkout a
cat a; git status -s
git checkout HEAD a
git checkout HEAD~1 a z
git status -s
git checkout HEAD -- .
git checkout HEAD~2 -- n
git checkout HEAD~2 -- d
rm -r d a; git checkout -- d
git checkout .
git status -s
git switch
git switch topic
git switch nothere
git switch t2
git switch HEAD~1
git switch --detach HEAD~1
echo c1 > c1; git add c1; git commit -qm c1
echo c2 > c2; git add c2; git commit -qm c2
git switch main
git switch -c new
git switch -c new
git switch -c new2 t2
git switch -C new main
git switch -C new
git switch -
git switch --orphan empty
git status
ls
echo o > o; git add o; git commit -m orphan
git switch main
git checkout --orphan full
git status -s
git commit -qm full
git checkout main
git checkout -B topic HEAD~1
git checkout main
git checkout -b x/y; git checkout -b x
git checkout -b 'bad name'
git checkout -b bad..name main
git switch main
git checkout -q --detach HEAD~2; for i in 1 2 3 4 5 6; do echo $i > f$i; git add f$i; git commit -qm "lost $i"; done
git checkout main
git checkout main topic
git checkout a nothere
git checkout main -- nothere
git checkout -b new3 -- a
git checkout -b new3 a
git switch main topic
echo a > topic; git checkout topic
git checkout topic --
rm topic
git checkout --
git checkout HEAD
git checkout -q @{-1}
git checkout main
git checkout main^0
git checkout -
