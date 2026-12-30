# files that a program turns into text for people, and none of that for who does not want it
git init -q q; cd q; echo '*.up diff=up' > .gitattributes; git config diff.up.textconv 'tr a-z A-Z <'; echo one > a.up; git add .; git commit -qm one; echo two >> a.up
git diff; git diff --textconv; git diff --no-textconv; git diff --no-textconv --stat; git diff --no-ext-diff --no-textconv HEAD -- a.up
git commit -qam two; git show --format=%s; git show --format=%s --no-textconv; git log -1 -p --format=%s --no-textconv; git show HEAD:a.up; git show --no-textconv HEAD:a.up
git blame --no-textconv a.up
echo three > ../b.up; git diff --no-index --no-textconv a.up ../b.up
