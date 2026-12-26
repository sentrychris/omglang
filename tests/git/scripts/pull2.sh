git init -q a; cd a; for i in 1 2; do seq $i 9 > f; echo $i > x$i; git add .; git commit -qm c$i; done; cd ..
git init -q v2; cd v2; echo mine > f; git pull ../a main; git status -s; git log --oneline; cat f; cd ..
cd v2; git add f; git pull ../a main; git status -s; git log --oneline; cd ..
cd v2; git pull --rebase ../a main; git status -s; cd ..
cd v2; rm f; git rm -q --cached f; ls; git status -s; git pull --rebase ../a main; git log --oneline -1; git status -s; ls; cd ..
git init -q --bare v3; cd v3; git pull ../a; cd ..
git init -q v4; cd v4; echo 1 > x1; git pull ../a main; git status -s; cd ..; git init -q v5; cd v5; seq 2 9 > f; git add f; git pull ../a main; git status -s; cd ..; git init -q v6; cd v6; echo other > o; git add o; git pull ../a main; git status -s; ls; cd ..; git init -q v7; cd v7; git pull -q ../a main; git status; git reflog; git pull; git pull origin; cd ..
