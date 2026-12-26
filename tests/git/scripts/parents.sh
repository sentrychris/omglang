git init -q a; cd a; echo a > f; git add f; git commit -qm 1; echo b > f; git commit -qam 2
git checkout -q -b s HEAD~1; echo c > f; git commit -qam s; git checkout -q main; git merge s -m x; echo d > f; git add f; git commit -qm m
git cat-file -p HEAD | grep parent; git log --graph --oneline; git merge-base --independent HEAD~1 s; git merge-base --independent s HEAD~1; git merge-base --independent HEAD s HEAD~1; git checkout -q -b t HEAD~2; echo t > t; git add t; git commit -qm t; echo e > f; git add f; git commit -qm t2
git merge main s; echo z > f; git add f; git commit -qm n; git cat-file -p HEAD | grep parent; git checkout -q s; git merge -q -s ours t main -m o; git cat-file -p HEAD | grep parent; git log --graph --oneline --all
