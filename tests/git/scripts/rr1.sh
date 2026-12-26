printf '%s\n' 's() { printf "%s\n" "$@"; }' 'r() { cat .git/MERGE_RR 2>/dev/null | tr "\0" "\n"; (cd .git/rr-cache 2>/dev/null && find . -type f | sort | while read f; do echo "$(tr "\n" , < $f) $f"; done); }' > fn; git init -q q; cd q; git config rerere.enabled true; . ../fn; s 1 2 3 4 5 6 7 8 9 > f; git add .; git commit -qm a; git checkout -q -b x; s 1 2 3 x 5 6 7 8 9 > f; git commit -qam x; git checkout -q main; s 1 2 3 y 5 6 7 8 9 > f; git commit -qam y
. ../fn; git merge x; echo "[$?]"; r; git rerere status; echo; git rerere remaining; echo; git rerere diff
. ../fn; s 1 2 3 xy 5 6 7 8 9 > f; git rerere diff; git rerere status; git rerere remaining; git add f; git rerere remaining; git rerere status; git commit -qm m; echo "[$?]"; r
. ../fn; git reset -q --hard HEAD~1; git merge x; echo "[$?]"; r; cat f; git status -s; git rerere status; git rerere remaining; git rerere diff
. ../fn; git reset -q --hard; git merge --rerere-autoupdate x; echo "[$?]"; git status -s; git commit -qm m2; echo "[$?]"
. ../fn; git reset -q --hard HEAD~1; git config rerere.autoupdate true; git merge x; git status -s; git reset -q --hard; git merge --no-rerere-autoupdate x; git status -s; git config --unset rerere.autoupdate
. ../fn; git rerere forget f; echo "[$?]"; r; git rerere status; git diff; git rerere forget f; echo "[$?]"
. ../fn; git checkout -m f; git rerere; r; git rerere clear; r; git rerere; r; git rerere clear
. ../fn; git reset -q --hard; git checkout -q x; git merge main; cat f; r; git reset -q --hard; git checkout -q main; s 0 0 0 1 2 3 y 5 6 7 8 9 > f; git commit -qam up; git merge x; cat f; r
. ../fn; s 0 0 0 1 2 3 other 5 6 7 8 9 > f; git add f; git rerere; r; git rerere; git commit -qm m3; r; git rerere gc; r
. ../fn; git rerere nope; echo "[$?]"; git rerere -h; echo "[$?]"; git rerere --rerere-autoupdate; echo "[$?]"; git rerere forget; echo "[$?]"; git rerere forget nope; echo "[$?]"; git rerere status extra; echo "[$?]"
