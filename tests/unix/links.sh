# Links: ln, readlink, realpath, and what ls, cp, mv and rm do with them.
t() { echo "\$ $*"; "$@"; echo "= $?"; }
here=$PWD
p() { echo "\$ ${*//$here/HERE}"; "$@" | while read -r l; do echo "${l/#$here/HERE}"; done; echo "= ${PIPESTATUS[0]}"; }
mkdir -p d/e
echo text > d/f
echo "-- ln"
t ln -s f d/to-f
t ln -s nowhere lost
t ln -s d to-d
t ln -s f d/to-f
t ln -sf e d/to-f
t readlink d/to-f
t ln -sfn f d/to-f
t readlink d/to-f
p ln -s "$here/d/f" to-d
p readlink to-d/f
t ln -s ../d/f d/e
t cat d/e/f
t ln -s d/f
t readlink f
t ln -sv ../x d/x
t ln -sT d to-d
t ln -s a b nosuch
t ln -st d/e a b
t ls d/e
t ln
echo "-- ls"
t ls
t ls -F
t ls -F d
t ls to-d
t ls -F to-d
t ls -d to-d lost
t ls lost
t ls -L d
ls -l lost to-d | while read -r mode n _ _ size _ _ _ rest; do echo "$mode $n $size $rest"; done
ls -l d | while read -r mode n _ _ size _ _ _ rest; do echo "$mode $n $rest"; done
ls -ld to-d/ | while read -r mode n _; do echo "$mode $n"; done
echo "-- readlink and realpath"
t readlink d
t readlink nosuch
t readlink -n lost
t readlink -n lost to-d
p readlink -f lost
p readlink -f to-d/e/f
p readlink -f to-d/e/../nosuch
p readlink -f nosuch/a
p readlink -m nosuch/a/../b
p readlink -e lost
p readlink -e to-d/to-f to-d/e
t ln -s round1 round2
t ln -s round2 round1
t readlink -f round1
p readlink -f d/f/
p readlink -f d/
p realpath to-d .
p realpath lost
p realpath nosuch/a
p realpath -m nosuch/a
p realpath -e lost
p realpath -s to-d/../lost
t realpath / /.. //usr/..//
echo "-- cp"
t cp lost here
t cp d/to-f here
t cat here
t cp -r d all
t readlink all/to-f all/x all/f
t cat all/to-f
t cp -r d all
t ls all/d
t cp -r lost lost2
t readlink lost2
t cp -a to-d dd
t readlink dd
t cp -rL to-d deep
t cp -r all/to-f here
t readlink here
t cp f all/e
t cat all/e/f
t cp -P f p
t readlink p
echo "-- mv and rm"
t mv lost all
t readlink all/lost
t mv to-d all/e
t readlink all/e/to-d
t rm all/e/to-d dd
t ls d
t ln -s ../d all/dir
t rm -r all
t ls d
t ls
