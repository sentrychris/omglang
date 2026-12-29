# signing with what merges, picks and applies, and refusing what is not signed
git config --global gpg.format ssh; git config --global user.signingKey ~/.ssh/ada.pub; echo "ada@example.org $(cat ~/.ssh/ada.pub)" > ~/.ssh/allowed; git config --global gpg.ssh.allowedSignersFile ~/.ssh/allowed
git init -q r && cd r && echo a > a && git add a && git commit -q -S -m one
git checkout -q -b side; echo b > b; git add b; git commit -q -S -m side; git tag -s -m 'the side' s1; echo c >> b; git commit -q -a -m 'side, not signed'
git checkout -q main; echo m > m; git add m; git commit -q -m main
git merge --verify-signatures side
git merge --verify-signatures side~1 -m merged -S; git log -1 --format='%G? %s %p'; git reset -q --hard HEAD~1
git merge -v --verify-signatures side~1 -m merged; git log -1 --format='%G? %s %p'; git reset -q --hard HEAD~1
git -c merge.verifySignatures=true merge side; git -c merge.verifySignatures=true merge --no-verify-signatures -q side; git log -1 --format='%G? %s'; git reset -q --hard HEAD~1
git -c commit.gpgSign=true merge -q side; git log -1 --format='%G? %s'; git reset -q --hard HEAD~1
git merge s1; git cat-file commit HEAD; git log -1 --show-signature; git reset -q --hard HEAD~1
git merge -q --log s1; git log -1 --format=%B; git reset -q --hard HEAD~1
git merge --verify-signatures s1 -q; git log -1 --format=%B; git reset -q --hard HEAD~1
git tag -a -m 'plain' s2 side~1; git merge -q s2; git cat-file commit HEAD | head -5; git reset -q --hard HEAD~1
git checkout -q -b ff side~2; git merge s1; git log -1 --format='%s %p'; git checkout -q main
git cherry-pick -S side; git log -1 --format='%G? %s'; git reset -q --hard HEAD~1
git cherry-pick side~1; git log -1 --format='%G? %s'; git -c commit.gpgSign=true cherry-pick side; git log -1 --format='%G? %s'; git -c commit.gpgSign=true cherry-pick --no-gpg-sign --allow-empty side~2; git log -1 --format='%G? %s'
git revert --abort; git cherry-pick --abort; git revert -S --no-edit HEAD; git log -1 --format='%G? %s'; git reset -q --hard HEAD~3
git checkout -q -b re side; git rebase -q -S main; git log --format='%G? %s'
git rebase -q -f main; git log --format='%G? %s'; git -c commit.gpgSign=true rebase -q -f main; git log --format='%G? %s'; git -c commit.gpgSign=true rebase -q -f --no-gpg-sign main; git log --format='%G? %s'
git -c commit.gpgSign=true rebase -q --apply -f main; git log --format='%G? %s'; git rebase -q --apply -S -f main; git log --format='%G? %s'
git -c sequence.editor="sed -i '2s/pick/squash/'" rebase -q -i -S main; git log --format='%G? %s'
git format-patch -q -o ../p main; git checkout -q -b am main; git am -q -S ../p/*; git log --format='%G? %s'; git reset -q --hard main; git -c commit.gpgSign=true am -q ../p/*; git log -1 --format='%G? %s'
git commit-tree -S -m tree HEAD^{tree} -p HEAD | tee ../id; git log -1 --format='%G? %s' $(cat ../id); git -c commit.gpgSign=true commit-tree -m tree HEAD^{tree} | xargs git log -1 --format='%G? %s'; git commit-tree -S"$HOME/.ssh/bob" --no-gpg-sign -m tree HEAD^{tree} | xargs git log -1 --format='%G? %s'
cd ..; git init -q far; cd far; echo f > f; git add f; git commit -q -m far; git pull -q --verify-signatures ../r side; git pull -q --verify-signatures --allow-unrelated-histories --no-rebase ../r side~1; git pull -q -S --allow-unrelated-histories --no-rebase ../r side; git log -1 --format='%G? %s'
git init -q ../empty; cd ../empty; git pull --verify-signatures ../r side; git log --oneline; git pull -q --verify-signatures ../r s1; git log --oneline
cd ../r; git fast-export --signed-tags=strip s1 | tail -9; git fast-export --signed-tags=warn-strip s1 | grep -c SIGNATURE; git fsck; git bundle create -q ../b s1; git bundle verify -q ../b
git stash list; echo x >> a; git -c commit.gpgSign=true stash -q; git log -1 --format='%G? %s' stash; git -c commit.gpgSign=true notes add -m note HEAD; git log -1 --format='%G? %s' refs/notes/commits
git replace --graft main; git log -1 --format='%G?' refs/replace/$(git rev-parse main); git tag -s -f -m again s1 main; git tag -v s1; git rev-list --format=%G? -1 side; git shortlog --format='%G? %s' main; git for-each-ref --format='%(refname) %(contents:signature)' refs/tags
