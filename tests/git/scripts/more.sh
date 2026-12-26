git init -q r
cd r
git init --bare ../b.git
mkdir sub; cd sub
echo 1 > in
git status
git add in; git status -s; git status
git commit -m "in sub"
echo 2 > ../top; echo 3 > in
git status
git status -s
git add .
git status -s
git add -A
git status -s
git diff --cached
git commit -v -m "two"
cd ..
ln -s top link; git add link; git commit -m link
rm link; echo file > link; git status; git diff; git add link; git commit -m "now a file"
mkdir x; echo 1 > x/1; echo 2 > x/2; git add x; git commit -qm x; rm -r x; echo x > x
git status
git add -A
git status
git commit -m "folder to file"
printf 'one\ntwo\nthree\nfour\nfive\nsix\nseven\neight\n' > long; git add long; git commit -qm long; mv long longer; echo nine >> longer
git add -A; git status
git commit -m renamed
git add --dry-run top nothing
git add -n .
echo q > new; git add -N new; git status; git diff; git status -s; git commit -m "no"
git add new; git commit -m "yes"
git mv new top
git mv -f new top
git status -s
git mv -k nothing top x
git mv x/ y
mkdir k; git mv top link k
git status
git mv k l
git status -s
git commit -qm "into l"; git log --stat -1
echo a > f1; git add f1; echo b >> f1; git rm f1; git rm --cached f1; git status -s
git commit -F f1
git add f1; git commit -F f1
git commit --allow-empty -m one -m two -m three
git commit --allow-empty --fixup HEAD
git commit --allow-empty --squash HEAD~1 -m more
git commit --allow-empty -C HEAD~2
git log -4
git commit --allow-empty -m x --trailer "Reviewed-by: Bob <b@c>" --trailer "Fixes=12"
git log -1
git commit --allow-empty -m "$(printf 'subject   \n\n\n\nbody\n# not a remark\n\n\n')"
git log -1
git commit --allow-empty --cleanup=verbatim -m "$(printf 'subject   \n\n\n\nbody\n# remark\n\n\n')"
git log -1 --format=%B
git commit --dry-run
echo 7 > seven; git add seven; git commit --dry-run; git commit --short; git commit --porcelain
git commit -m seven seven top
git commit --amend -m "seven b" --author=Ada
git commit --amend -m "seven c" --author="Zoe <z@z>"
git log --format='%an %ae %s' -3
