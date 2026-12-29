# commits and tags that are signed with a key of ssh
git init -q r && cd r && echo a > a && git add a
git commit -S -m one
git config gpg.format ssh
git commit -S -m one
git config --global gpg.format ssh; git config --global user.signingKey ~/.ssh/ada
git commit -S -m one; git cat-file commit HEAD
git log --format='%G? [%GS] [%GK] [%GF] [%GP] [%GT] %s'
git verify-commit HEAD
echo "ada@example.org namespaces=\"git\" $(cat ~/.ssh/ada.pub)" > ~/.ssh/allowed; git config --global gpg.ssh.allowedSignersFile ~/.ssh/allowed
git verify-commit HEAD
git verify-commit -v HEAD
git verify-commit --raw HEAD
git log --format='%G? [%GS] [%GK] [%GF] [%GP] [%GT] %s'
git log --format='%GG|'
git log --show-signature
git log --oneline --show-signature
git show --show-signature --stat
git -c log.showSignature=true log --no-show-signature --oneline
git -c log.showSignature=true log --oneline
git commit -q --allow-empty -m 'not signed'; git verify-commit HEAD
git log --show-signature --format=%h.%G?
git -c commit.gpgSign=true commit -q --allow-empty -m two; git log -1 --format=%G?
git -c commit.gpgSign=true commit -q --no-gpg-sign --allow-empty -m three; git log -1 --format=%G?
git commit -q -S"$HOME/.ssh/bob.pub" --allow-empty -m 'by bob'; git log -1 --format='%G? [%GS] [%GK] [%GT]'; git verify-commit HEAD
git log -1 --show-signature --format=%s
git commit -q --amend --allow-empty -m amended; git log -1 --format="%G? %s"; git verify-commit HEAD
git commit -q --amend --allow-empty -S -m "amended, signed"; git log -1 --format="%G? %s"; git commit -q --amend --allow-empty --no-edit; git log -1 --format="%G? %s"; git commit -q --amend --allow-empty --no-edit -S
git commit -S/none/key --allow-empty -m bad
git -c user.signingKey= commit -S --allow-empty -m bad
git -c user.signingKey= -c gpg.ssh.defaultKeyCommand="cat $HOME/.ssh/none" commit -S --allow-empty -m bad
git tag -s v1 -m 'first version'; git cat-file tag v1; git tag -v v1
git verify-tag v1
git verify-tag -v v1
git verify-tag --raw v1
git verify-tag --format='%(tag) %(tagger) %(contents:subject)|%(contents:body)|%(contents:signature)|' v1
git tag -v --format='%(tag) %(contents)|' v1
git tag -u ~/.ssh/bob v2 -m 'by bob'; git tag -v v2
git tag -a v3 -m 'not signed'; git tag -v v3; git verify-tag v3; git verify-tag HEAD; git verify-tag none; git tag light; git tag -v light
git -c tag.gpgSign=true tag v4 -m 'by a setting'; git tag -v v4
git -c tag.gpgSign=true tag v5 -m five; git -c tag.gpgSign=true tag --no-sign v6 -m six; git verify-tag v5 v6
git -c tag.forceSignAnnotated=true tag -a v7 -m seven; git verify-tag v7; git -c tag.forceSignAnnotated=true tag v8; git cat-file -t v8
git tag -s -m x v9 -u /none/key; git -c tag.gpgSign=true tag -a v10 -m ten; git -c tag.forceSignAnnotated=true tag v11 -m eleven; git -c tag.forceSignAnnotated=true tag --no-sign v12 -m twelve; git verify-tag v10; git verify-tag v11; git verify-tag v12
git tag -n3; git tag -l --format='%(refname:short) %(contents:subject)|%(contents:lines=1)|%(contents:size)' 'v[12]'
git show v1 --stat; git show --show-signature v1 -s
git cat-file commit HEAD > c; sed -i s/amended/changed/ c; git hash-object -t commit -w c > id; git verify-commit $(cat id); echo $?
git log -1 --format='%G? [%GS] [%GK] [%GT]' $(cat id)
git verify-commit none; git log -1 --format="%C(auto)%G? %C(red)%GS" --color HEAD~4
git verify-commit HEAD:a
cat ~/.ssh/ada.pub > ~/.ssh/gone; git -c gpg.ssh.revocationFile=$HOME/.ssh/gone verify-commit HEAD~4; git -c gpg.ssh.revocationFile=$HOME/.ssh/nothing verify-tag v1
echo "ada@example.org,*@example.com valid-before=\"20200101\" $(cat ~/.ssh/ada.pub)" > ~/.ssh/old; git -c gpg.ssh.allowedSignersFile=$HOME/.ssh/old verify-tag v1
echo "*@example.com,ada $(cat ~/.ssh/ada.pub)" > ~/.ssh/two; git -c gpg.ssh.allowedSignersFile=$HOME/.ssh/two verify-tag v1; git -c gpg.ssh.allowedSignersFile=$HOME/.ssh/none verify-tag v1
git -c gpg.minTrustLevel=fully verify-tag v1; echo $?; git -c gpg.minTrustLevel=ultimate verify-tag v1; git -c gpg.minTrustLevel=much verify-tag v1
git -c gpg.format=paper commit -S --allow-empty -m bad
git -c commit.gpgSign=true -c gpg.ssh.program=/none/program commit --allow-empty -m bad
