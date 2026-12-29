#!/bin/bash
# Plays a script with the git that is given and prints all that it says.
#
#   tests/git/play.sh GIT SCRIPT FOLDER [KEYS KEYGEN]
#
# KEYS is a folder with keys of ssh, which come into ~/.ssh, and KEYGEN the ssh-keygen
# that signs with them.
#
# Each line of a script is one bash. The folder stays from line to line,
# variables do not. The clock of the commits goes on by a minute with each line.

git=$1 script=$2 base=$3
mkdir -p "$base/bin" "$base/home" "$base/w" || exit 1
base=$(cd "$base" && pwd -P)
ln -sf "$git" "$base/bin/git"
if [ -n "${4:-}" ]; then
    mkdir -p -m 700 "$base/home/.ssh"
    cp -p "$4"/* "$base/home/.ssh"
    ln -sf "$5" "$base/bin/ssh-keygen"
fi
printf '[user]\n\tname = Ada\n\temail = ada@example.org\n[init]\n\tdefaultBranch = main\n[protocol "file"]\n\tallow = always\n' > "$base/home/.gitconfig"

# play <n> <line>
play() {
    local at="$((1700000000 + 60 * $1)) +0100"
    env -i PATH="$base/bin:/usr/bin:/bin" HOME="$base/home" LC_ALL=C.UTF-8 TZ=UTC TERM=dumb GIT_CONFIG_NOSYSTEM=1 GIT_PAGER=cat GIT_EDITOR=: \
        GIT_AUTHOR_DATE="$at" GIT_COMMITTER_DATE="$at" GIT_TEST_DATE_NOW="${at% *}" GIT_MERGE_AUTOEDIT=no \
        /bin/bash -c "cd \"\$1\" 2> /dev/null; $2
r=\$?; pwd > $base/cwd; exit \$r" bash "$(cat "$base/cwd")" < /dev/null > "$base/out" 2> "$base/err"
    local code=$?
    cat "$base/out"
    if [ $code != 0 ]; then echo "[$code]"; fi
    # newer versions of bash call themselves by their name there
    sed -e 's/^environment: line/bash: line/' -e 's/^/! /' "$base/err"
}

echo "$base/w" > "$base/cwd"
n=0
while IFS= read -r line || [ -n "$line" ]; do
    case $line in ''|'#'*) continue ;; esac
    n=$((n + 1))
    echo "\$ $line"
    play $n "$line"
done < "$script" | sed "s:$base/:/:g"

# what is left behind
echo "$base/w" > "$base/cwd"
play 0 'find . -name .git -prune -o -name objects -prune -o -name "*.sample" -prune -o -path "*/info/exclude" -prune -o -type f -print | sort
for d in $(find . -name HEAD -not -path "*/logs/*" -not -path "*/refs/*" | sort); do d=${d%/HEAD}; echo "== $d"; cat $d/HEAD
git --git-dir=$d for-each-ref; git --git-dir=$d ls-files -s
(cd $d/logs 2> /dev/null && find . -type f | sort | while read -r f; do echo "-- $f"; cat "$f"; done); done' | sed "s:$base/:/:g"
