# zip, unzip
umask 022
mkdir -p t/sub/deep t/empty; printf 'one\n' > t/a; seq 1 9999 > t/sub/numbers; : > t/zero; echo x > "t/two words"; printf 'x' > t/sub/deep/é; head -c 3000 /dev/zero > t/block
chmod 600 t/a; chmod 755 t/zero; chmod 555 t/sub/numbers; ln -s a t/link
find t -type f -exec touch -d 2024-05-06T07:08:10Z {} +; touch -d 2024-05-06T07:08:10Z t/sub/deep t/sub t/empty t
echo "-- make and list"
zip -r a t > /dev/null; echo "$?"; unzip -l a | sed 's|.*link$|link|; s/ [0-9]* files/ files/' | sort
unzip -t a.zip | tail -n 1; unzip -t a.zip t/a | tail -n 1
echo "-- unpack"
mkdir out; unzip -q a.zip -d out; echo "$?"; (cd out && find t | sort | while read -r f; do stat -c '%n %a %Y' "$f"; done) | grep -v link; diff -r t out/t && echo same; [ -h out/t/link ] || echo link followed
unzip -d some a t/a 't/s*é' | sed 's/ *$//' | sort; find some | sort
unzip -p a 't/two*'; unzip a t/nothing > /dev/null; echo "$?"; unzip -l a -x 't/s*' | tail -n 1
mkdir flat; unzip -jq a -d flat; ls flat
echo "-- there already"
echo mine > some/t/a; unzip -nq a t/a -d some; cat some/t/a; unzip -oq a t/a -d some; cat some/t/a
echo mine > some/t/a; echo n | unzip -q a t/a -d some; cat some/t/a; echo y | unzip -q a t/a -d some; cat some/t/a
echo "-- options"
zip -qry links.zip t; mkdir l; unzip -q links.zip -d l; [ -h l/t/link ] && readlink l/t/link; diff -r t l/t && echo same
zip -0q stored.zip t/sub/numbers; [ "$(wc -c < stored.zip)" -gt 48000 ] && echo stored; unzip -p stored.zip | cmp - t/sub/numbers && echo same
zip -9 best t/block t/zero | sed 's/9[0-9]%/9x%/; s/100%/9x%/'; zip -1q fast t/sub/numbers; zip -9q most t/sub/numbers; [ "$(wc -c < most.zip)" -lt "$(wc -c < fast.zip)" ] && echo smaller
zip -jqr names t/sub; unzip -l names.zip | sed 's/.*   //' | sort; zip -Dqr nodirs t -x 't/sub/*' '*link'; unzip -l nodirs | sed 's/.*   //' | sort
echo "-- add, replace, delete"
zip b t/a > /dev/null; zip b t/zero t/block | sed 's/ (.*//'; echo longer than before > t/a; zip b t/a | sed 's/ (.*//'; unzip -p b t/a; unzip -l b | tail -n 1; zip -d b t/zero; echo "$?"; unzip -l b | sed 's/.*   //'; unzip -tq b
echo "-- mistakes"
zip c nothing > /dev/null; echo "$?"; ls c.zip; zip -q c nothing t/a; echo "$?"; unzip -l c | tail -n 1
echo no archive > no.zip; unzip no > /dev/null; echo "$?"; unzip -l not-there > /dev/null; echo "$?"
head -c 5000 a.zip > cut.zip; unzip cut > /dev/null; echo "$?"
echo "-- what does not get smaller"
head -c 300 /dev/urandom > noise; zip n noise | sed 's/noise.*(/(/'; unzip -p n | cmp - noise && echo same
echo "-- the time of now"
mkdir -p old/dir; echo f > old/dir/f; touch -d 2001-02-03 old/dir/f old/dir; zip -qr old old
# Use the filesystem clock for both the marker and the new directories.
# touch sets a time that can be a little ahead of the filesystem.
: > mark
unzip -q -d as old; unzip -q -D -d dirs old; unzip -q -DD -d all old
for f in as dirs all; do for g in old/dir old/dir/f; do [ $f/$g -ot mark ] && echo "$f/$g is old" || echo "$f/$g is new"; done; done
echo "-- names from Windows"
# one empty file, Отчёт.txt in code page 866
name='\216\342\347\361\342.txt'
{ printf 'PK\003\004\024\0\0\0\0\0\0\140\041\130\0\0\0\0\0\0\0\0\0\0\0\0\011\0\0\0'"$name"
printf 'PK\001\002\024\0\024\0\0\0\0\0\0\140\041\130\0\0\0\0\0\0\0\0\0\0\0\0\011\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0'"$name"
printf 'PK\005\006\0\0\0\0\001\0\001\0\067\0\0\0\047\0\0\0\0\0'; } > windows.zip
LC_ALL=ru_RU.UTF-8 unzip -l windows | sed -n 's/.*  *//p' | grep txt; unzip -O CP866 -q windows; ls *.txt; unzip -O nonsense -l windows 2> /dev/null; echo "$?"
