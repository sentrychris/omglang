# git for others on OMG OS: the service git daemon, and what git on another computer
# starts here through ssh. What it prints was compared with git 2.43 on Linux.
exec 2>&1
export GIT_AUTHOR_DATE='1700000000 +0000' GIT_COMMITTER_DATE='1700000000 +0000'
git config --global user.name Ada; git config --global user.email ada@example.org; git config --global init.defaultBranch main
git init -q w; cd w; echo one > a; git add a; git commit -qm one; cd ..
mkdir -m 755 srv; git clone -q --bare w srv/a.git; git clone -q --bare w srv/b.git; touch srv/a.git/git-daemon-export-ok
printf '%s\n' '#!/bin/sh' 'echo "$(id -u) $REMOTE_ADDR"; echo to the errors >&2; ! grep -q refs/heads/no' > srv/a.git/hooks/pre-receive; chmod 755 srv/a.git/hooks/pre-receive; chown -R nobody:nogroup srv
PORT=${PORT:-9418}
echo "-- as a service, for the user nobody"
git daemon --detach --port=$PORT --pid-file="$PWD/pid" --user=nobody --enable=receive-pack --base-path="$PWD/srv"; echo "$?"
git daemon --detach --port=$PORT; echo "$?"
U=git://127.0.0.1:$PORT; git clone -q $U/a.git c; git -C c log --format=%s; git ls-remote $U/b.git; git ls-remote $U/w
cd c || exit 1; echo two > b; git add b; git commit -qm two; git push $U/a.git main; git push -q $U/a.git main:no; cd ..
git --git-dir=srv/a.git log --format=%s; git --git-dir=srv/a.git for-each-ref; ls -l srv/a.git/refs/heads/main | cut -d' ' -f1,3
for i in 1 2 3 4 5 6 7 8; do git ls-remote $U/a.git HEAD > said.$i & done; wait $(jobs -p); cat said.* | sort | uniq -c
kill "$(cat pid)"; until ! git ls-remote $U/a.git > /dev/null 2>&1; do sleep 0.1; done; echo over
echo "-- through a shell on this computer"
printf '%s\n' '#!/bin/sh' 'shift; exec /bin/sh -c "$1"' > ssh; printf '%s\n' '#!/bin/sh' 'shift; exec git-shell -c "$1"' > ssh2; chmod 755 ssh ssh2; export GIT_SSH_VARIANT=simple
for s in ssh ssh2; do export GIT_SSH_COMMAND="$PWD/$s"; git clone -q "host:$PWD/w" $s.c; git -C $s.c push -q origin HEAD:$s; git archive "--remote=host:$PWD/w" $s | tar t; done; git -C w for-each-ref --format='%(refname)'
git-shell -c 'ls /'; echo "$?"; git-shell < /dev/null; echo "$?"
