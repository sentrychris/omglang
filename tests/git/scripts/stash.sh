git init -q .; echo 1 > a; echo b > b; git add .; git stash; git stash list; git stash show; git stash pop; git commit -qm one
git stash; git stash apply stash@{3}; git stash nothere; git stash drop
echo 2 > a; git add a; echo 3 > a; echo new > n; git stash push -u -m "my words"
git log --format="%H %T %P %an %cn %B" --all; ls -a .git; cat .git/logs/refs/stash; cat .git/logs/HEAD
git stash show; git stash show -p --include-untracked; git stash show --only-untracked --name-status; git stash show --stat -p 0; git stash list
git stash pop --index
git stash; echo 9 > a; git stash apply; git stash list
git add a; git stash apply; git add a; git commit -qm nine; git stash pop
cat a; ls .git; cat .git/AUTO_MERGE; git stash; git stash pop
git reset -q --hard; git stash branch br; git status -s; git stash list; git log --oneline -3
git stash store -m x HEAD; git stash store; git stash create; echo 5 > a; git stash create hello; git stash store $(git stash create hello); git stash store -m own $(git stash create hello); git stash list; git stash drop 7; git stash drop HEAD; git stash clear x
git stash drop 1; git stash list; cat .git/logs/refs/stash; git stash drop stash@{0}; git stash list; ls .git .git/logs/refs
git reset -q --hard; mkdir d; echo x > d/x; echo y > d/y; git add d; git commit -qm d; echo x2 > d/x; echo y2 > d/y; echo a2 > a; git add d/y; echo t > d/t
git stash push -- d/x; git status -s; git stash pop
git stash push -m d d; git status -s; git stash list; git stash pop --index; git status -s
git stash push -u -- d; git status -s; ls d; git stash pop; git status -s
git stash -k; git status -s; git stash drop; git stash -k -q; git status -s; echo a3 > a; git stash pop; git reset -q --hard; git stash pop
cd d; echo z > z; git stash -a -q; git stash show --include-untracked; git stash apply; cd ..; echo other > d/z; git reset -q --hard; git stash apply; git stash apply --index; rm d/z d/t; git stash pop; git status -s
git add a d/x; echo more > b; git stash push --staged; git status -s; git stash show -p; git stash pop
git reset -q --hard; seq 1 20 > l; git add l; git commit -qm l; sed -i 's/^3$/three/' l; git add l; sed -i 's/^17$/seventeen/' l; git stash --staged; git diff; git stash pop; git diff HEAD; git reset -q --hard
sed -i 's/^3$/three/' l; git add l; sed -i 's/^3$/drei/;s/^4$/vier/' l; git stash --staged; git status -s; git reset -q --hard
git rm -q a; echo b9 > b; git stash; git status -s; git stash pop; git status -s; git stash; git stash pop --index; git status -s; git reset -q --hard
git mv a c; chmod +x b; ln -s b s; git add s; git stash; git status -s; git stash show; git stash pop -q; git status -s; git stash pop -q; git reset -q --hard
echo q > a; git stash; echo w > a; git commit -qam w; git stash apply; git stash; git add a; git stash apply; git checkout -q -f; git stash apply -q; git diff; git stash drop -q; git reset -q --hard
git checkout -q --detach; echo det > a; git stash; git stash list; git stash pop; git stash save some words here; git stash list; git stash pop 0 1; git stash branch; git stash branch br; git stash branch new2 0; git branch
git reset -q --hard; git clean -fdq; echo 1 >> a; git stash; echo 2 >> b; git stash; echo 3 >> l; git stash; git stash list; git stash pop 1; git stash list; git log --oneline -g stash; git rev-list -g stash; git stash clear; git stash list; git stash apply
git reset -q --hard; printf 'ig\n' > .gitignore; git add .gitignore; git commit -qm ig; echo i > ig; echo u > u; git stash; git stash -u; ls; git stash -a; ls; git stash pop; git stash pop; ls
git config stash.showPatch true; echo 6 > a; git stash; git stash show; git config stash.showStat false; git stash show; git config stash.showPatch false; git stash show; git stash push -S -u; git stash apply -x
git stash clear; echo keep > a; echo in > b; git add b; git stash push --keep-index -- a; git status -s; git stash show; git stash pop; git stash push -k -- b; git status -s; git stash list --stat; git stash list --format='%gd|%H|%gs'
