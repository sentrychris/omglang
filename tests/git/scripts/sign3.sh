# merging tags that are signed: what the message and the commit keep of them
git config --global gpg.format ssh; git config --global user.signingKey ~/.ssh/ada.pub; echo "ada@example.org $(cat ~/.ssh/ada.pub)" > ~/.ssh/allowed; git config --global gpg.ssh.allowedSignersFile ~/.ssh/allowed
git init -q r && cd r && echo a > a && git add a && git commit -q -S -m one
for n in 1 2 3 4; do git checkout -q -b b$n main; echo $n > f$n; git add f$n; git commit -q -m "file $n"; done; git checkout -q main
git tag -s -m 'by ada' t1 b1; git tag -u ~/.ssh/bob -m 'by bob' t2 b2; git tag -a -m 'by nobody' t3 b3; git tag -s -m 'by ada too' -m 'and more' t4 b4
git merge -q --no-ff t2; git log -1 --format=%B; git log -1 --show-signature --oneline; git reset -q --hard HEAD~1
git merge -q t1 t2; git log -1 --format=%B; git log -1 --show-signature --oneline; git reset -q --hard HEAD~1
git merge -q t3 t4 t1; git log -1 --format=%B; git log -1 --show-signature --oneline; git reset -q --hard HEAD~1
git merge -q --no-ff -S t4; git log -1 --show-signature; git verify-commit HEAD; git cat-file commit HEAD | grep -c SIGNATURE; git reset -q --hard HEAD~1
git -c gpg.ssh.allowedSignersFile= merge -q --no-ff t1; git log -1 --format=%B; git reset -q --hard HEAD~1
echo x > f1; git add f1; git commit -q -m conflict; git merge t1; cat .git/MERGE_HEAD; echo y > f1; git add f1; git commit -q --no-edit; git cat-file commit HEAD; git log -1 --show-signature --oneline
git fmt-merge-msg < /dev/null; git fetch -q . tag t1; git fmt-merge-msg < .git/FETCH_HEAD
git log --color=always --show-signature --oneline -4; git log --color=always --show-signature -1 b1
git log --show-signature --graph --oneline -5; git log --show-signature --graph --format=%s -5; git log --show-signature --format=reference -2; git log --show-signature --format=raw -1; git log --log-size --show-signature -1 main~1
git reflog --show-signature -2; git show -s --show-signature --format=format:%h t1 t2; git diff-tree -s --pretty=oneline --show-signature HEAD~2; git rev-list --show-signature -1 HEAD~2; git rev-list --format='%G? %GS' -3 HEAD
git clone -q . ../c; cd ../c; git pull -q --no-rebase ../r tag t4; git log -1 --format=%B; git describe; git tag -v t4; git cat-file -t t4
git shortlog -s t1; git request-pull main . t4
