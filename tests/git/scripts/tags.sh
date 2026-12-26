git init -q .; git tag; git tag v0; echo 1 > a; git add a; git commit -qm "one

body of one"; echo 2 > a; git commit -qam two
git tag v1.0 HEAD~1; git tag v1.10; git tag v1.9; git tag
git tag v1.0; git tag -f v1.0; git tag -f v1.0
git tag -a v2 -m "version two"; git cat-file -p v2 2>/dev/null || git show v2
git tag -m "second" -m "with more
lines" v3 HEAD~1
git tag -a v4; git tag -a v4 -m ''
GIT_EDITOR='cat .git/TAG_EDITMSG; echo typed >' git tag -a v5
printf 'from\nfile\n\n\n# x\n' > f; git tag -F f v6; git show v6
git tag -n; git tag -n2; git tag -n9 'v3'; git tag -l 'v1*'; git tag --sort=v:refname; git tag --sort=-version:refname; git tag --sort=-taggerdate
git tag --contains HEAD; git tag --contains HEAD~1; git tag --points-at HEAD~1; git tag --merged HEAD~1; git tag --no-merged HEAD~1
git tag -d v5 nothere v6; git tag -d v5
git tag 'bad name'; git tag ''; git tag -a x nothere -m x; git tag x nothere; git tag HEAD
git tag -a nest -m nest v2; git tag tree HEAD^{tree}; git tag blob HEAD:a; git tag -a tt -m tt HEAD:a
git for-each-ref; git for-each-ref refs/tags/v1*; git for-each-ref refs/heads; git for-each-ref refs/hea
git for-each-ref --format='%(refname:short) %(objecttype) %(*objecttype) %(*objectname:short) %(taggername) %(taggeremail) %(creatordate:iso) %(contents:subject)|%(contents:body)|'
git for-each-ref --format='%(refname:lstrip=1) %(refname:lstrip=-1) %(refname:rstrip=1) %(tree:short) %(parent:short) %(numparent) %(authorname) %(authoremail:trim) %(authordate:short) %(committerdate:unix)' refs/heads refs/tags/v1.0
git for-each-ref --shell --format='a=%(refname) b=%(subject)'; git for-each-ref --python --format='%(refname), %(contents)' refs/tags/v3; git for-each-ref --tcl --format='%(contents)' refs/tags/v3; git for-each-ref --perl --format='%(contents)' refs/tags/v3
git for-each-ref --count=2 --sort=-refname; git for-each-ref --sort=objectsize --format='%(objectsize) %(refname)'; git for-each-ref --format='%(nothere)'; git for-each-ref --format='%(refname'
git for-each-ref --format='%(color:red)%(refname)%(color:reset)' refs/heads; git for-each-ref --color --format='%(color:red)%(refname)%(color:reset) %00 %%' refs/heads
git for-each-ref --format='%(contents:lines=1)|%(contents:size)|%(body)|%(trailers)' refs/tags; git for-each-ref --points-at HEAD; git for-each-ref --merged HEAD~1; git for-each-ref --contains HEAD~1 refs/heads
git tag --format='%(refname:strip=2) %(tag) %(object) %(type)'; git tag --column=always; git tag -l --column=row
git log --oneline --decorate; git reflog show v1.0; git tag --create-reflog lg; cat .git/logs/refs/tags/lg
