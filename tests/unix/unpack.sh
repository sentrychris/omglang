# unxz, xzcat, bunzip2, bzcat, unzstd, zstdcat, and tar with their files
given=${0%/*}/../archives/packed
for f in small noise empty one words runs; do for k in xz bz2 zst; do cat "$given/$f.usual.$k" > $f.$k; done; done
touch -d 2024-05-06T07:08:09Z small.*; chmod 640 small.*
echo "-- to standard output"
xzcat small.xz > small; wc -c small; bzcat small.bz2 | cmp - small && echo same; zstdcat small.zst | cmp - small && echo same
unxz -c words.xz | wc -c; bunzip2 -c words.bz2 | wc -c; unzstd -c words.zst | wc -c
xzcat < small.xz | cmp - small && echo same; bunzip2 < small.bz2 | cmp - small && echo same; unzstd < small.zst | cmp - small && echo same
xzcat small.xz one.xz empty.xz small.xz | wc -c; bzcat one.bz2 one.bz2; zstdcat one.zst one.zst; echo; rm small
echo "-- in the place of the file"
unxz small.xz; echo "$?"; ls s*; stat -c '%a %s %Y' small; bunzip2 small.bz2 < /dev/null; echo "$?"; ls s*; rm small
bunzip2 small.bz2; echo "$?"; ls s*; stat -c '%a %s %Y' small; rm small
unzstd -q small.zst; echo "$?"; ls s*; stat -c '%a %s %Y' small; rm small; unzstd -q --rm small.zst; ls s*
unxz -k noise.xz; ls n*; unxz -f noise.xz; ls n*; bunzip2 -kf noise.bz2; ls n*; unzstd -q -f noise.zst -o other; cmp noise other && echo same
bunzip2 empty.bz2 one.bz2; echo "$?"; wc -c empty one; rm empty one; unxz empty.xz one.xz; echo "$?"; wc -c empty one
echo "-- names"
cat words.xz > words.txz; cat words.bz2 > words.tbz2; cat words.zst > words.tzst; unxz words.txz; ls w*; mv words.tar a; bunzip2 words.tbz2; ls w*; cmp a words.tar && echo same; rm words.tar; unzstd -q words.tzst; ls w*
cat words.xz > words.foo; unxz words.foo > /dev/null; [ "$?" != 0 ] && echo no; unzstd -q words.foo; echo "$?"; unxz nothing.xz; echo "$?"; bunzip2 nothing.bz2; echo "$?"; unzstd nothing.zst; echo "$?"
echo "-- damaged"
for k in xz bz2 zst; do head -c 3000 words.$k > cut.$k; { head -c 3000 words.$k; printf 'XXXX'; tail -c +3005 words.$k; } > bad.$k; done
unxz -t words.xz cut.xz; echo "$?"; unxz bad.xz; echo "$?"; unxz cut.xz; echo "$?"; xzcat bad.xz > /dev/null; echo "$?"
bunzip2 -t words.bz2; echo "$?"; bunzip2 -t cut.bz2; echo "$(($? > 0))"; bunzip2 bad.bz2; echo "$(($? > 0))"
unzstd -qt words.zst; echo "$?"; unzstd -qt cut.zst; echo "$?"; unzstd -q bad.zst; echo "$?"; ls cut* bad*
echo text > plain.xz; xzcat plain.xz; echo "$?"; xzcat -f plain.xz; echo "$?"; cat small.xz words.bz2 > x.xz 2> /dev/null; bzcat small.xz 2> /dev/null; echo "$(($? > 0))"
{ cat words.bz2; echo more; } > more.bz2; bzcat more.bz2 | wc -c
echo "-- tar"
given=$given/../given
for k in xz bz2 zst; do mkdir $k; tar -xf "$given/gnu.tar.$k" -C $k; echo "$?"; tar -tf "$given/gnu.tar.$k" | wc -l; done
cat xz/in/a.txt; diff -r xz bz2 && diff -r bz2 zst && echo the same; find xz | wc -l
tar -tJf "$given/gnu.tar.xz" | head -n 1; tar tjf "$given/gnu.tar.bz2" | head -n 1; tar --zstd -tf "$given/gnu.tar.zst" | head -n 1; cat "$given/gnu.tar.xz" | tar -xJOf - in/a.txt
tar -tzf "$given/gnu.tar.xz" > /dev/null; echo "$?"
